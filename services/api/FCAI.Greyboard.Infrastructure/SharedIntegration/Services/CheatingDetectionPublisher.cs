using Greyboard.Application.Abstractions.CourseManagement.DTOs;
using Greyboard.Application.Abstractions.CourseManagement.Services;
using Greyboard.Infrastructure.SharedIntegration.Abstractions;
using Greyboard.Infrastructure.SharedIntegration.Messages;
using Greyboard.Infrastructure.SharedIntegration.Settings;
using Microsoft.Extensions.Logging;

namespace Greyboard.Infrastructure.SharedIntegration.Services;

public class CheatingDetectionPublisher : ICheatingDetectionPublisher
{
    private readonly IProducer<CheatingDetectionMessage> _producer;
    private readonly MessageBrokerSettings _brokerSettings;
    private readonly CheatingDetectionServiceSettings _cheatingSettings;
    private readonly CheatingDetectionDispatchQueue _dispatchQueue;
    private readonly ILogger<CheatingDetectionPublisher> _logger;

    public CheatingDetectionPublisher(
        IProducer<CheatingDetectionMessage> producer,
        MessageBrokerSettings brokerSettings,
        CheatingDetectionServiceSettings cheatingSettings,
        CheatingDetectionDispatchQueue dispatchQueue,
        ILogger<CheatingDetectionPublisher> logger)
    {
        _producer = producer;
        _brokerSettings = brokerSettings;
        _cheatingSettings = cheatingSettings;
        _dispatchQueue = dispatchQueue;
        _logger = logger;
    }

    public async Task PublishAsync(CheatingDetectionPublishDto dto, CancellationToken cancellationToken = default)
    {
        var message = new CheatingDetectionMessage
        {
            QuizSubmissionId = dto.QuizSubmissionId,
            QuizId = dto.QuizId,
            StudentUserId = dto.StudentUserId,
            UserFullName = dto.UserFullName,
            StudentIdInCourse = dto.StudentIdInCourse,
            VideoPath = dto.VideoPath,
            VideoSize = dto.VideoSize,
            VideoDuration = dto.VideoDuration,
            SubmittedAt = dto.SubmittedAt
        };

        if (string.Equals(_cheatingSettings.Mode, "Http", StringComparison.OrdinalIgnoreCase))
        {
            if (string.IsNullOrWhiteSpace(_cheatingSettings.BaseUrl))
            {
                _logger.LogWarning(
                    "CheatingDetectionServiceSettings:BaseUrl is empty. Skipping cheating detection for quiz submission {SubmissionId}.",
                    dto.QuizSubmissionId);
                return;
            }

            await _dispatchQueue.EnqueueAsync(message, cancellationToken);
            _logger.LogInformation(
                "Queued HTTP cheating detection job for quiz submission {SubmissionId}.",
                dto.QuizSubmissionId);
            return;
        }

        if (!_brokerSettings.Enabled)
        {
            _logger.LogWarning(
                "Cheating detection AI / message broker is disabled. Skipping cheating detection publish for quiz submission {SubmissionId}.",
                dto.QuizSubmissionId);
            return;
        }

        try
        {
            _producer.Send(message);
        }
        catch (Exception ex)
        {
            _logger.LogError(
                ex,
                "Failed to publish cheating detection message for quiz submission {SubmissionId}. Submission was still saved.",
                dto.QuizSubmissionId);
        }
    }
}
