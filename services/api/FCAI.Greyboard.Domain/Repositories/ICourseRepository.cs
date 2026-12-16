using Greyboard.Domain.Entities.CourseManagement.Enums;

namespace FCAI.Greyboard.Domain.Repositories;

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
    DateTime? EnrollmentDate,
    StudentIdGenerationType IdGenType = StudentIdGenerationType.Manual,
    bool AllowDownloads = false,
    bool RestrictToSingleDevice = false);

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
