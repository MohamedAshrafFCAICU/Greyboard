using Greyboard.Application.Abstractions.CourseManagement.DTOs;

namespace Greyboard.Application.Abstractions.CourseManagement.Services;

public interface ICheatingDetectionPublisher
{
    Task PublishAsync(CheatingDetectionPublishDto dto, CancellationToken cancellationToken = default);
}
