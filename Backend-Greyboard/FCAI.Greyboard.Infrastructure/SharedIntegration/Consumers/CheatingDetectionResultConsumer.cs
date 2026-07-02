using FCAI.Greyboard.Domain.Entities.Classwork.Quiz;
using FCAI.Greyboard.Domain.Repositories;
using Greyboard.Infrastructure.SharedIntegration.Abstractions;
using Greyboard.Infrastructure.SharedIntegration.Messages;
using Greyboard.Infrastructure.SharedIntegration.Settings;
using Microsoft.Extensions.DependencyInjection;
using Microsoft.Extensions.Logging;

namespace Greyboard.Infrastructure.SharedIntegration.Consumers;

public class CheatingDetectionResultConsumer : IConsumer
{
    private readonly IMessageBroker _messageBroker;
    private readonly MessageBrokerSettings _settings;
    private readonly IServiceScopeFactory _scopeFactory;
    private readonly ILogger<CheatingDetectionResultConsumer> _logger;
    private bool _isListening;

    public CheatingDetectionResultConsumer(
        IMessageBroker messageBroker,
        MessageBrokerSettings settings,
        IServiceScopeFactory scopeFactory,
        ILogger<CheatingDetectionResultConsumer> logger)
    {
        _messageBroker = messageBroker;
        _settings = settings;
        _scopeFactory = scopeFactory;
        _logger = logger;
    }

    public void StartListening()
    {
        if (_isListening)
            return;

        _logger.LogInformation("Starting cheating detection result consumer");
        _messageBroker.Subscribe<CheatingDetectionResultMessage>(_settings.CheatingDetectionResultQueueName, HandleMessage);
        _isListening = true;
    }

    public void StopListening()
    {
        _isListening = false;
        _logger.LogInformation("Stopped cheating detection result consumer");
    }

    private void HandleMessage(CheatingDetectionResultMessage message)
    {
        _logger.LogInformation(
            "Received cheating detection result for quiz submission {SubmissionId} with risk score {RiskScore}",
            message.QuizSubmissionId,
            message.RiskScore);

        Task.Run(async () => await ProcessMessageAsync(message)).GetAwaiter().GetResult();
    }

    private async Task ProcessMessageAsync(CheatingDetectionResultMessage message)
    {
        try
        {
            using var scope = _scopeFactory.CreateScope();
            var unitOfWork = scope.ServiceProvider.GetRequiredService<IUnitOfWork>();

            var submission = await unitOfWork.Repository<QuizSubmission, Guid>().GetByIdAsync(message.QuizSubmissionId);
            if (submission is null)
            {
                _logger.LogWarning("Quiz submission {SubmissionId} not found when processing cheating report.", message.QuizSubmissionId);
                return;
            }

            var report = CheatingDetectionReport.Create(
                message.QuizSubmissionId,
                message.RiskScore,
                message.SuspiciousBehavior,
                message.DetectedObjects,
                message.ReportJson);

            await unitOfWork.Repository<CheatingDetectionReport, Guid>().AddAsync(report);
            
            var quiz = await unitOfWork.Repository<Quiz, Guid>().GetByIdForUpdateAsync(submission.QuizId);
            if (quiz is not null)
            {
                var highestRisk = quiz.RiskScore ?? 0;
                if (message.RiskScore > highestRisk)
                {
                    quiz.UpdateRiskScore(message.RiskScore);
                    unitOfWork.Repository<Quiz, Guid>().Update(quiz);
                }
            }

            await unitOfWork.SaveChangesAsync();
            _logger.LogInformation("Successfully saved cheating detection report for submission {SubmissionId}", message.QuizSubmissionId);
        }
        catch (Exception ex)
        {
            _logger.LogError(ex, "Failed to process cheating detection result for submission {SubmissionId}", message.QuizSubmissionId);
        }
    }
}
