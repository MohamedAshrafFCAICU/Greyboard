using Greyboard.Domain.Entities.CourseManagement;

namespace Greyboard.Domain.SharedKernel.Interfaces;

public interface ICourseEnrollmentRepository
{
    Task<CourseEnrollment?> GetEnrollmentAsync(Guid courseId, Guid userId, CancellationToken cancellationToken = default);
}
