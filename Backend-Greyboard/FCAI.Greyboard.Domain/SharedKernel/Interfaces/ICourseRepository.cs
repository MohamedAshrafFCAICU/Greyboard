using Greyboard.Domain.Entities.CourseManagement.Enums;

namespace Greyboard.Domain.SharedKernel.Interfaces;

public record CourseListProjection(
    Guid CourseId,
    string CourseName,
    string? CourseCode,
    string? Description,
    string? CoverImageUrl,
    int NumberOfStudentsEnrolled,
    Guid CreatorId,
    string CreatorName,
    CourseRole? EnrollmentRole,
    DateTime? EnrollmentDate);

public interface ICourseRepository
{
    Task<List<CourseListProjection>> GetEnrolledCoursesAsync(
        Guid userId,
        string? search = null,
        CancellationToken cancellationToken = default);

    Task<(List<CourseListProjection> Items, int TotalCount)> GetPublicCoursesNotEnrolledAsync(
        Guid userId,
        string? search,
        int pageIndex,
        int pageSize,
        CancellationToken cancellationToken = default);

    Task<List<CourseListProjection>> GetArchivedEnrolledCoursesAsync(
        Guid userId,
        string? search = null,
        CancellationToken cancellationToken = default);
}
