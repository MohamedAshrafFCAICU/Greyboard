using Greyboard.Domain.Entities.Classwork;
using Greyboard.Domain.SharedKernel.Interfaces;
using Greyboard.Infrastructure.SharedIntegration.Abstractions;
using Greyboard.Infrastructure.SharedIntegration.Messages;
using Greyboard.Infrastructure.SharedIntegration.Settings;
using Microsoft.Extensions.DependencyInjection;
using Microsoft.Extensions.Logging;

namespace Greyboard.Infrastructure.SharedIntegration.Consumers;

public class PlagiarismResultConsumer : IConsumer
{
    private readonly IMessageBroker _messageBroker;
    private readonly MessageBrokerSettings _settings;
    private readonly IServiceProvider _serviceProvider;
    private readonly ILogger<PlagiarismResultConsumer> _logger;
    private bool _isListening;

    public PlagiarismResultConsumer(
        IMessageBroker messageBroker,
        MessageBrokerSettings settings,
        IServiceProvider serviceProvider,
        ILogger<PlagiarismResultConsumer> logger)
    {
        _messageBroker = messageBroker;
        _settings = settings;
        _serviceProvider = serviceProvider;
        _logger = logger;
    }

    public void StartListening()
    {
        if (_isListening)
            return;

        _logger.LogInformation("Starting plagiarism result consumer");
        _messageBroker.Subscribe<PlagiarismResultMessage>(_settings.PlagiarismResultQueueName, HandleMessage);
        _isListening = true;
    }

    public void StopListening()
    {
        _isListening = false;
        _logger.LogInformation("Stopped plagiarism result consumer");
    }

    private void HandleMessage(PlagiarismResultMessage message)
    {
        _logger.LogInformation(
            "Received plagiarism result for assignment {AssignmentId} with status {Status}",
            message.AssignmentId,
            message.Status);

        if (message.Status != "completed")
        {
            _logger.LogWarning(
                "Plagiarism check for assignment {AssignmentId} failed with error: {Error}",
                message.AssignmentId,
                message.Error);
            return;
        }

        try
        {
            ProcessPlagiarismResultsAsync(message).GetAwaiter().GetResult();
        }
        catch (Exception ex)
        {
            _logger.LogError(ex, "Error processing plagiarism results for assignment {AssignmentId}", message.AssignmentId);
        }
    }

    private async Task ProcessPlagiarismResultsAsync(PlagiarismResultMessage message)
    {
        using var scope = _serviceProvider.CreateScope();
        var unitOfWork = scope.ServiceProvider.GetRequiredService<IUnitOfWork>();

        if (!Guid.TryParse(message.AssignmentId, out var assignmentId))
        {
            _logger.LogError("Invalid assignment ID format: {AssignmentId}", message.AssignmentId);
            return;
        }

        _logger.LogInformation(
            "Processing plagiarism results for assignment {AssignmentId}: {TotalSubmissions} submissions, {SuspiciousPairs} suspicious pairs",
            assignmentId,
            message.Summary.TotalSubmissions,
            message.Summary.SuspiciousPairsCount);

        var processedCount = 0;
        var errorCount = 0;

        foreach (var submissionResult in message.Submissions)
        {
            try
            {
                // Check if a plagiarism report already exists for this submission
                var existingReport = await unitOfWork.Repository<PlagiarismReport, Guid>()
                    .GetFirstOrDefaultAsync(
                        r => r.AssignmentSubmissionId == submissionResult.AssignmentSubmissionId,
                        CancellationToken.None);

                if (existingReport != null)
                {
                    // Update existing report
                    var reportForUpdate = await unitOfWork.Repository<PlagiarismReport, Guid>()
                        .GetByIdForUpdateAsync(existingReport.Id, CancellationToken.None);

                    if (reportForUpdate != null)
                    {
                        reportForUpdate.UpdateReport(
                            submissionResult.Confidence,
                            submissionResult.Category,
                            submissionResult.RiskScore,
                            submissionResult.ReportJson,
                            submissionResult.IsCheated);

                        _logger.LogInformation(
                            "Updated plagiarism report for submission {SubmissionId}: Category={Category}, RiskScore={RiskScore}, IsCheated={IsCheated}",
                            submissionResult.AssignmentSubmissionId,
                            submissionResult.Category,
                            submissionResult.RiskScore,
                            submissionResult.IsCheated);
                    }
                }
                else
                {
                    // Create new report
                    var newReport = PlagiarismReport.Create(
                        submissionResult.AssignmentSubmissionId,
                        submissionResult.Confidence,
                        submissionResult.Category,
                        submissionResult.RiskScore,
                        submissionResult.ReportJson,
                        submissionResult.IsCheated);

                    await unitOfWork.Repository<PlagiarismReport, Guid>()
                        .AddAsync(newReport, CancellationToken.None);

                    _logger.LogInformation(
                        "Created plagiarism report for submission {SubmissionId}: Category={Category}, RiskScore={RiskScore}, IsCheated={IsCheated}",
                        submissionResult.AssignmentSubmissionId,
                        submissionResult.Category,
                        submissionResult.RiskScore,
                        submissionResult.IsCheated);
                }

                processedCount++;
            }
            catch (Exception ex)
            {
                _logger.LogError(
                    ex,
                    "Error processing plagiarism result for submission {SubmissionId}",
                    submissionResult.AssignmentSubmissionId);
                errorCount++;
            }
        }

        // Save plagiarism reports first
        await unitOfWork.SaveChangesAsync(CancellationToken.None);

        // Mark assignment plagiarism check as completed in a separate transaction
        var assignmentRepo = unitOfWork.Repository<Assignment,Guid>();
        var assignment = await assignmentRepo
            .GetByIdForUpdateAsync(assignmentId, CancellationToken.None);
        
        if (assignment != null)
        {
            assignment.MarkPlagiarismCheckAsCompleted();
            assignmentRepo.Update(assignment);
            await unitOfWork.SaveChangesAsync(CancellationToken.None);
            _logger.LogInformation("Marked assignment {AssignmentId} plagiarism check as completed", assignmentId);
        }

        _logger.LogInformation(
            "Completed processing plagiarism results for assignment {AssignmentId}: {ProcessedCount} processed, {ErrorCount} errors",
            assignmentId,
            processedCount,
            errorCount);
    }
}
