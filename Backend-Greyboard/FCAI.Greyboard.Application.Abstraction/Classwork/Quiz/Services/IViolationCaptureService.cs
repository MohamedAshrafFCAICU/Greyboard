using Greyboard.Application.Abstractions.CourseManagement.DTOs;

namespace Greyboard.Application.Abstractions.CourseManagement.Services;

public interface IViolationCaptureService
{
    Task<List<ViolationCaptureResponse>> GetViolationCapturesAsync(Guid courseId, Guid userId, Guid quizId, Guid? submissionId, CancellationToken cancellationToken = default);
    Task<(byte[] Content, string ContentType, string FileName)> GetViolationCaptureFileAsync(Guid courseId, Guid userId, Guid quizId, string fileName, CancellationToken cancellationToken = default);
}
