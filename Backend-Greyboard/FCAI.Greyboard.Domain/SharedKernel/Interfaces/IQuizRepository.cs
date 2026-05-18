using Greyboard.Domain.Entities.Classwork;

namespace Greyboard.Domain.SharedKernel.Interfaces;

public record QuizSubmissionStatusProjection(Guid QuizId, bool HasSubmission);

public interface IQuizRepository
{
    Task<Quiz?> GetQuizWithQuestionsAndOptionsAsync(Guid quizId, CancellationToken cancellationToken = default);
    Task<Quiz?> GetQuizWithQuestionsAndOptionsForUpdateAsync(Guid quizId, CancellationToken cancellationToken = default);
    Task<List<Quiz>> GetQuizzesByCourseIdAsync(Guid courseId, CancellationToken cancellationToken = default);
    Task<List<QuizSubmissionStatusProjection>> GetQuizSubmissionStatusesAsync(Guid courseId, Guid studentUserId, CancellationToken cancellationToken = default);
}
