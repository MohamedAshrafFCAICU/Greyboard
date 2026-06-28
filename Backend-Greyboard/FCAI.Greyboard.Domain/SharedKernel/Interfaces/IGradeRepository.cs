using Greyboard.Domain.Entities.Classwork;

namespace Greyboard.Domain.SharedKernel.Interfaces;

public record GradeBookGradeItemProjection(
    Guid GradeItemId,
    string Name,
    decimal TotalPoints,
    int OrderIndex,
    string Type,
    Guid? AssignmentId,
    Guid? QuizId,
    Guid? AttendanceId,
    bool IsPublished);

public record GradeBookStudentProjection(
    Guid StudentUserId,
    string? StudentIdInCourse,
    string FullName);

public record GradeBookGradeProjection(
    Guid GradeItemId,
    Guid StudentUserId,
    decimal Score);

public interface IGradeRepository
{
    Task<List<GradeBookGradeItemProjection>> GetGradeItemsForCourseAsync(Guid courseId, bool publishedOnly = false, CancellationToken cancellationToken = default);
    Task<List<GradeBookGradeProjection>> GetGradesForCourseAsync(Guid courseId, List<Guid> gradeItemIds, CancellationToken cancellationToken = default);
    Task<int> GetMaxOrderIndexAsync(Guid courseId, CancellationToken cancellationToken = default);
}
