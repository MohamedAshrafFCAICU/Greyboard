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
    private readonly MessageBrokerSettings _settings;
    private readonly ILogger<CheatingDetectionPublisher> _logger;

    public CheatingDetectionPublisher(
        IProducer<CheatingDetectionMessage> producer,
        MessageBrokerSettings settings,
        ILogger<CheatingDetectionPublisher> logger)
    {
        _producer = producer;
        _settings = settings;
        _logger = logger;
    }

    public Task PublishAsync(CheatingDetectionPublishDto dto, CancellationToken cancellationToken = default)
    {
        if (!_settings.Enabled)
        {
            _logger.LogWarning(
                "Cheating detection AI / message broker is disabled. Skipping cheating detection publish for quiz submission {SubmissionId}.",
                dto.QuizSubmissionId);
            return Task.CompletedTask;
        }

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

        return Task.CompletedTask;
    }
}
