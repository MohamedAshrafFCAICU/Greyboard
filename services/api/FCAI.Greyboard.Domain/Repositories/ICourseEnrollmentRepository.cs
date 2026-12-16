using Greyboard.Domain.Entities.CourseManagement;
using Greyboard.Domain.Entities.CourseManagement.Enums;

namespace FCAI.Greyboard.Domain.Repositories;

public record EnrollmentMemberProjection(
    Guid UserId,
    string FirstName,
    string LastName,
    string Email,
    string? ProfilePicUrl,
    string? StudentIdInCourse,
    CourseRole Role,
    DateTime EnrollmentRequestedAt,
    string? BoundDeviceName = null,
    string? BoundDevicePlatform = null,
    DateTime? DeviceBoundAt = null);

public record PendingEnrollmentProjection(
    Guid UserId,
    string FirstName,
    string LastName,
    string Email,
    string? ProfilePicUrl,
    string? StudentIdInCourse,
    DateTime RequestedAt);

public interface ICourseEnrollmentRepository
{
    Task<CourseEnrollment?> GetEnrollmentAsync(Guid courseId, Guid userId, CancellationToken cancellationToken = default);
    Task<CourseEnrollment?> GetEnrollmentForUpdateAsync(Guid courseId, Guid userId, CancellationToken cancellationToken = default);
    Task<CourseEnrollment?> GetEnrollmentIncludingDeletedAsync(Guid courseId, Guid userId, CancellationToken cancellationToken = default);
    Task<CourseEnrollment?> GetEnrollmentIncludingDeletedForUpdateAsync(Guid courseId, Guid userId, CancellationToken cancellationToken = default);
    Task<List<EnrollmentMemberProjection>> GetAcceptedEnrollmentsAsync(Guid courseId, CancellationToken cancellationToken = default);
    Task<List<PendingEnrollmentProjection>> GetPendingEnrollmentsAsync(Guid courseId, CancellationToken cancellationToken = default);
    Task AddAsync(CourseEnrollment enrollment, CancellationToken cancellationToken = default);
    Task<List<CourseEnrollment>> GetPendingEnrollmentsForUpdateAsync(Guid courseId, CancellationToken cancellationToken = default);
    Task<int> GetMaxAutoStudentIdAsync(Guid courseId, CancellationToken cancellationToken = default);
    Task<bool> IsStudentIdInUseAsync(Guid courseId, string studentId, CancellationToken cancellationToken = default);
    Task<List<CourseEnrollment>> GetEnrollmentsByUserIdsForUpdateAsync(Guid courseId, List<Guid> userIds, CancellationToken cancellationToken = default);
    Task<List<CourseEnrollment>> GetAllActiveEnrollmentsForUpdateAsync(Guid courseId, CancellationToken cancellationToken = default);
}
