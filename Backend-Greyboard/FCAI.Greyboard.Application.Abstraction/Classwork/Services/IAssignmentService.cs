using FCAI.Greyboard.Application.Abstraction.SharedKernel.Services;
using Greyboard.Application.Abstractions.Classwork.DTOs;

namespace Greyboard.Application.Abstractions.Classwork.Services;

public interface IAssignmentService
{
    Task<AssignmentDetailResponse> CreateAssignmentAsync(
        Guid courseId, Guid userId, CreateAssignmentRequest request,
        List<(Stream Stream, string FileName, string? ContentType)> attachments,
        CancellationToken cancellationToken = default);

    Task<AssignmentDetailResponse> UpdateAssignmentAsync(
        Guid courseId, Guid assignmentId, Guid userId, UpdateAssignmentRequest request,
        List<(Stream Stream, string FileName, string? ContentType)>? newAttachments,
        CancellationToken cancellationToken = default);

    Task DeleteAssignmentAsync(Guid courseId, Guid assignmentId, Guid userId, CancellationToken cancellationToken = default);

    Task<List<AssignmentListItemResponse>> GetAllAssignmentsAsync(Guid courseId, Guid userId, CancellationToken cancellationToken = default);

    Task<AssignmentDetailResponse> GetAssignmentByIdAsync(Guid courseId, Guid assignmentId, Guid userId, CancellationToken cancellationToken = default);

    Task<FileDownloadResult> DownloadAttachmentAsync(Guid courseId, Guid assignmentId, Guid attachmentId, Guid userId, CancellationToken cancellationToken = default);

    Task<SubmissionResponse> SubmitAssignmentAsync(
        Guid courseId, Guid assignmentId, Guid userId,
        List<(Stream Stream, string FileName, string? ContentType)> files,
        CancellationToken cancellationToken = default);

    Task<SubmissionResponse?> GetStudentSubmissionAsync(Guid courseId, Guid assignmentId, Guid userId, CancellationToken cancellationToken = default);

    Task DeleteSubmissionAsync(Guid courseId, Guid assignmentId, Guid userId, CancellationToken cancellationToken = default);

    Task<List<AssignmentSubmissionListItemResponse>> GetAssignmentSubmissionsAsync(
        Guid courseId, Guid assignmentId, Guid userId, CancellationToken cancellationToken = default);

    Task<InstructorSubmissionDetailResponse> GetSubmissionDetailsForInstructorAsync(
        Guid courseId, Guid assignmentId, Guid submissionId, Guid userId, CancellationToken cancellationToken = default);

    Task<FileDownloadResult> DownloadSubmissionAttachmentAsync(
        Guid courseId, Guid assignmentId, Guid submissionId, Guid attachmentId, Guid userId, CancellationToken cancellationToken = default);

    Task<PlagiarismReportResponse> GetPlagiarismReportAsync(
        Guid courseId, Guid assignmentId, Guid submissionId, Guid userId, CancellationToken cancellationToken = default);

    Task UpdatePlagiarismStatusAsync(
        Guid courseId, Guid assignmentId, Guid submissionId, Guid userId, UpdatePlagiarismStatusRequest request, CancellationToken cancellationToken = default);
}
