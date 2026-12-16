using Greyboard.Application.Abstractions.CourseManagement.DTOs;

namespace Greyboard.Application.Abstractions.CourseManagement.Services;

public interface IEnrollmentService
{
    Task<GetCourseEnrollmentsResponse> GetCourseEnrollmentsAsync(Guid courseId, Guid userId, CancellationToken cancellationToken = default);
    Task<GetWaitingListResponse> GetWaitingListAsync(Guid courseId, Guid userId, CancellationToken cancellationToken = default);
    Task RespondToEnrollmentAsync(Guid courseId, Guid userId, RespondToEnrollmentRequest request, CancellationToken cancellationToken = default);
    Task<RespondToEnrollmentsBulkResponse> RespondToEnrollmentsBulkAsync(Guid courseId, Guid userId, RespondToEnrollmentsBulkRequest request, CancellationToken cancellationToken = default);
    Task ManageEnrollmentAsync(Guid courseId, Guid userId, ManageEnrollmentRequest request, CancellationToken cancellationToken = default);
    Task ResetStudentDeviceAsync(Guid courseId, Guid userId, Guid studentUserId, CancellationToken cancellationToken = default);
}
