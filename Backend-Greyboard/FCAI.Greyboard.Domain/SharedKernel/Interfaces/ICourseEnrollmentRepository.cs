using Greyboard.Domain.Entities.CourseManagement;

namespace Greyboard.Domain.SharedKernel.Interfaces;

public interface ICourseEnrollmentRepository
{
    Task<CourseEnrollment?> GetEnrollmentAsync(Guid courseId, Guid userId, CancellationToken cancellationToken = default);
    Task<CourseEnrollment?> GetEnrollmentForUpdateAsync(Guid courseId, Guid userId, CancellationToken cancellationToken = default);
    Task AddAsync(CourseEnrollment enrollment, CancellationToken cancellationToken = default);
    Task<List<CourseEnrollment>> GetPendingEnrollmentsForUpdateAsync(Guid courseId, CancellationToken cancellationToken = default);
    Task<int> GetMaxAutoStudentIdAsync(Guid courseId, CancellationToken cancellationToken = default);
    Task<bool> IsStudentIdInUseAsync(Guid courseId, string studentId, CancellationToken cancellationToken = default);
}
