using FCAI.Greyboard.Domain.Entities.Classwork.Assignment;
using FCAI.Greyboard.Domain.Repositories;
using Greyboard.Infrastructure.SharedIntegration.Abstractions;
using Greyboard.Infrastructure.SharedIntegration.Messages;
using Microsoft.Extensions.DependencyInjection;
using Microsoft.Extensions.Logging;

namespace Greyboard.Infrastructure.SharedIntegration.Services;

public class PlagiarismResultProcessor : IPlagiarismResultProcessor
{
    private readonly IServiceProvider _serviceProvider;
    private readonly ILogger<PlagiarismResultProcessor> _logger;

    public PlagiarismResultProcessor(
        IServiceProvider serviceProvider,
        ILogger<PlagiarismResultProcessor> logger)
    {
        _serviceProvider = serviceProvider;
        _logger = logger;
    }

    public async Task<bool> ProcessAsync(PlagiarismResultMessage message, CancellationToken cancellationToken = default)
    {
        _logger.LogInformation(
            "Received plagiarism result for assignment {AssignmentId} with status {Status}",
            message.AssignmentId,
            message.Status);

        if (!string.Equals(message.Status, "completed", StringComparison.OrdinalIgnoreCase))
        {
            _logger.LogWarning(
                "Plagiarism check for assignment {AssignmentId} did not complete (Status={Status}, Error={Error})",
                message.AssignmentId,
                message.Status,
                message.Error);
            return false;
        }

        if (!Guid.TryParse(message.AssignmentId, out var assignmentId))
        {
            _logger.LogError("Invalid assignment ID format: {AssignmentId}", message.AssignmentId);
            return false;
        }

        using var scope = _serviceProvider.CreateScope();
        var unitOfWork = scope.ServiceProvider.GetRequiredService<IUnitOfWork>();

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
                var confidence = Math.Clamp(Math.Round(submissionResult.Confidence, 2), 0m, 999.99m);
                var riskScore = Math.Clamp(Math.Round(submissionResult.RiskScore, 2), 0m, 999.99m);
                var category = string.IsNullOrWhiteSpace(submissionResult.Category)
                    ? "Unknown"
                    : submissionResult.Category.Length > 100
                        ? submissionResult.Category[..100]
                        : submissionResult.Category;

                var existingReport = await unitOfWork.Repository<PlagiarismReport, Guid>()
                    .GetFirstOrDefaultAsync(
                        r => r.AssignmentSubmissionId == submissionResult.AssignmentSubmissionId,
                        cancellationToken);

                if (existingReport != null)
                {
                    var reportForUpdate = await unitOfWork.Repository<PlagiarismReport, Guid>()
                        .GetByIdForUpdateAsync(existingReport.Id, cancellationToken);

                    if (reportForUpdate != null)
                    {
                        reportForUpdate.UpdateReport(
                            confidence,
                            category,
                            riskScore,
                            submissionResult.ReportJson,
                            submissionResult.IsCheated);

                        _logger.LogInformation(
                            "Updated plagiarism report for submission {SubmissionId}: Category={Category}, RiskScore={RiskScore}, IsCheated={IsCheated}",
                            submissionResult.AssignmentSubmissionId,
                            category,
                            riskScore,
                            submissionResult.IsCheated);
                    }
                }
                else
                {
                    var newReport = PlagiarismReport.Create(
                        submissionResult.AssignmentSubmissionId,
                        confidence,
                        category,
                        riskScore,
                        submissionResult.ReportJson,
                        submissionResult.IsCheated);

                    await unitOfWork.Repository<PlagiarismReport, Guid>()
                        .AddAsync(newReport, cancellationToken);

                    _logger.LogInformation(
                        "Created plagiarism report for submission {SubmissionId}: Category={Category}, RiskScore={RiskScore}, IsCheated={IsCheated}",
                        submissionResult.AssignmentSubmissionId,
                        category,
                        riskScore,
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

        await unitOfWork.SaveChangesAsync(cancellationToken);

        var assignmentRepo = unitOfWork.Repository<Assignment, Guid>();
        var assignment = await assignmentRepo.GetByIdForUpdateAsync(assignmentId, cancellationToken);

        if (assignment != null)
        {
            assignment.MarkPlagiarismCheckAsCompleted();
            assignmentRepo.Update(assignment);
            await unitOfWork.SaveChangesAsync(cancellationToken);
            _logger.LogInformation("Marked assignment {AssignmentId} plagiarism check as completed", assignmentId);
        }

        _logger.LogInformation(
            "Completed processing plagiarism results for assignment {AssignmentId}: {ProcessedCount} processed, {ErrorCount} errors",
            assignmentId,
            processedCount,
            errorCount);

        return true;
    }
}
