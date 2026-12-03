using Greyboard.Application.Abstractions.Classwork.DTOs;

namespace Greyboard.Application.Abstractions.Classwork.Services;

public interface IGradeService
{
    Task AssignQuestionAnswerGradeAsync(
        Guid courseId, Guid quizId, Guid submissionId, Guid answerId,
        Guid userId, AssignQuestionAnswerGradeRequest request,
        CancellationToken cancellationToken = default);

    Task AssignSubmissionGradeAsync(
        Guid courseId, string type, Guid itemId, Guid submissionId,
        Guid userId, AssignSubmissionGradeRequest request,
        CancellationToken cancellationToken = default);

    Task PublishGradesAsync(
        Guid courseId, string type, Guid itemId,
        Guid userId,
        CancellationToken cancellationToken = default);

    Task<GradeBookResponse> GetGradeBookAsync(
        Guid courseId, Guid userId,
        CancellationToken cancellationToken = default);

    Task AssignGradeByStudentAsync(
        Guid courseId, Guid gradeItemId, Guid studentUserId,
        Guid userId, AssignGradeByStudentRequest request,
        CancellationToken cancellationToken = default);

    Task ReorderGradeItemsAsync(
        Guid courseId, Guid userId, ReorderGradeItemsRequest request,
        CancellationToken cancellationToken = default);

    Task UpdateGradeItemTotalPointsAsync(
        Guid courseId, Guid gradeItemId,
        Guid userId, UpdateGradeItemTotalPointsRequest request,
        CancellationToken cancellationToken = default);

    Task AddExternalGradesAsync(
        Guid courseId, Guid userId, Stream excelStream,
        CancellationToken cancellationToken = default);

    Task<byte[]> DownloadGradeBookAsync(
        Guid courseId, Guid userId,
        CancellationToken cancellationToken = default);
}
