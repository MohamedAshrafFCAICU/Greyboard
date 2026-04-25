using Greyboard.Application.Abstractions.CourseManagement.DTOs;

namespace Greyboard.Application.Abstractions.CourseManagement.Services;

public interface ICourseService
{
    Task<GetCourseResponse> GetCourseByIdAsync(Guid courseId, Guid userId, CancellationToken cancellationToken = default);
    Task<GetCourseResponse> UpdateCourseByIdAsync(Guid courseId, Guid userId, UpdateCourseRequest request, CancellationToken cancellationToken = default);
    Task LeaveCourseAsync(Guid courseId, Guid userId, CancellationToken cancellationToken = default);
    Task DeleteCourseAsync(Guid courseId, Guid userId, CancellationToken cancellationToken = default);
}
