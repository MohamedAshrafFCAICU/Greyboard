using Greyboard.Application.Abstractions.CourseManagement.DTOs;

using FCAI.Greyboard.Application.Abstraction.SharedKernel.Services;

namespace Greyboard.Application.Abstractions.CourseManagement.Services;

public interface IQuizService
{
    Task CreateQuizAsync(Guid courseId, Guid userId, CreateOrUpdateQuizRequest request, Dictionary<int, FileUploadRequest>? attachments, CancellationToken cancellationToken = default);
    Task UpdateQuizAsync(Guid courseId, Guid userId, CreateOrUpdateQuizRequest request, Dictionary<int, FileUploadRequest>? attachments, CancellationToken cancellationToken = default);
    Task RemoveQuizAsync(Guid courseId, Guid userId, Guid quizId, CancellationToken cancellationToken = default);
    Task<List<QuizListItemResponse>> GetQuizzesAsync(Guid courseId, Guid userId, CancellationToken cancellationToken = default);
    Task<QuizDetailResponse> GetQuizByIdAsync(Guid courseId, Guid userId, Guid quizId, CancellationToken cancellationToken = default);
}
