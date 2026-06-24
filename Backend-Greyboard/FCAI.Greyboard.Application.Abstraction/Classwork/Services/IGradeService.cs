using Greyboard.Application.Abstractions.Classwork.DTOs;

namespace Greyboard.Application.Abstractions.Classwork.Services;

public interface IGradeService
{
    // Feature 1: Grade individual quiz question answer
    Task AssignQuestionAnswerGradeAsync(
        Guid courseId, Guid quizId, Guid submissionId, Guid answerId,
        Guid userId, AssignQuestionAnswerGradeRequest request,
        CancellationToken cancellationToken = default);

    // Feature 2: Grade an entire submission (assignment or quiz)
    Task AssignSubmissionGradeAsync(
        Guid courseId, string type, Guid itemId, Guid submissionId,
        Guid userId, AssignSubmissionGradeRequest request,
        CancellationToken cancellationToken = default);

    // Feature 3: Publish grades for a grade item
    Task PublishGradesAsync(
        Guid courseId, string type, Guid itemId,
        Guid userId,
        CancellationToken cancellationToken = default);

    // Feature 4: Get the full gradebook matrix
    Task<GradeBookResponse> GetGradeBookAsync(
        Guid courseId, Guid userId,
        CancellationToken cancellationToken = default);

    // Feature 5: Assign grade directly by student + gradeItem
    Task AssignGradeByStudentAsync(
        Guid courseId, Guid gradeItemId, Guid studentUserId,
        Guid userId, AssignGradeByStudentRequest request,
        CancellationToken cancellationToken = default);

    // Feature 6: Reorder grade items
    Task ReorderGradeItemsAsync(
        Guid courseId, Guid userId, ReorderGradeItemsRequest request,
        CancellationToken cancellationToken = default);

    // Feature 7: Update a grade item's total points (with proportional rescaling)
    Task UpdateGradeItemTotalPointsAsync(
        Guid courseId, Guid gradeItemId,
        Guid userId, UpdateGradeItemTotalPointsRequest request,
        CancellationToken cancellationToken = default);

    // Feature 8: Import external grades from Excel
    Task AddExternalGradesAsync(
        Guid courseId, Guid userId, Stream excelStream,
        CancellationToken cancellationToken = default);

    // Feature 9: Download gradebook as Excel
    Task<byte[]> DownloadGradeBookAsync(
        Guid courseId, Guid userId,
        CancellationToken cancellationToken = default);
}
