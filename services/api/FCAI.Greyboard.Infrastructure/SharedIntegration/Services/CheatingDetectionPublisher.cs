using Greyboard.Application.Abstractions.CourseManagement.DTOs;
using Greyboard.Application.Abstractions.CourseManagement.Services;
using Greyboard.Infrastructure.SharedIntegration.Abstractions;
using Greyboard.Infrastructure.SharedIntegration.Messages;

namespace Greyboard.Infrastructure.SharedIntegration.Services;

public class CheatingDetectionPublisher : ICheatingDetectionPublisher
{
    private readonly IProducer<CheatingDetectionMessage> _producer;

    public CheatingDetectionPublisher(IProducer<CheatingDetectionMessage> producer)
    {
        _producer = producer;
    }

    public Task PublishAsync(CheatingDetectionPublishDto dto, CancellationToken cancellationToken = default)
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

        _producer.Send(message);
        return Task.CompletedTask;
    }
}
