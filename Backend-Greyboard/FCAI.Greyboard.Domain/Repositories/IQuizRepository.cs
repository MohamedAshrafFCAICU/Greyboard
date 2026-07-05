using FCAI.Greyboard.Domain.Entities.Classwork.Quiz;

namespace FCAI.Greyboard.Domain.Repositories;

public record QuizSubmissionStatusProjection(Guid QuizId, bool HasSubmission);

public record QuizSubmissionListProjection(
    Guid SubmissionId,
    string StudentFullName,
    string? StudentIdInCourse,
    DateTime SubmissionDateTime,
    string GradingStatus);

public record QuizSubmissionDetailProjection(
    Guid SubmissionId,
    string StudentFullName,
    string? StudentIdInCourse,
    DateTime SubmissionDateTime,
    decimal? TotalScore,
    string GradingStatus,
    List<QuizSubmissionQuestionProjection> Questions);

public record QuizSubmissionQuestionProjection(
    Guid QuestionId,
    int OrderIndex,
    string QuestionType,
    decimal Points,
    string QuestionText,
    string? AttachmentPath,
    int? CorrectOptionIndex,
    string? CorrectAnswer,
    List<QuizSubmissionOptionProjection> Options,
    QuizSubmissionAnswerProjection? StudentAnswer);

public record QuizSubmissionOptionProjection(
    Guid OptionId,
    int OrderIndex,
    string OptionText,
    bool IsCorrect);

public record QuizSubmissionAnswerProjection(
    Guid AnswerId,
    int? ChosenOptionIndex,
    string? TextAnswer,
    decimal? Score,
    bool? IsCorrect);

public record CheatingReportProjection(
    Guid SubmissionId,
    string StudentFullName,
    string? StudentIdInCourse,
    decimal RiskScore,
    string SuspiciousBehavior,
    string DetectedObjects,
    string ReportJson);

public interface IQuizRepository
{
    Task<Quiz?> GetQuizWithQuestionsAndOptionsAsync(Guid quizId, CancellationToken cancellationToken = default);
    Task<Quiz?> GetQuizWithQuestionsAndOptionsForUpdateAsync(Guid quizId, CancellationToken cancellationToken = default);
    Task<List<Quiz>> GetQuizzesByCourseIdAsync(Guid courseId, CancellationToken cancellationToken = default);
    Task<List<QuizSubmissionStatusProjection>> GetQuizSubmissionStatusesAsync(Guid courseId, Guid studentUserId, CancellationToken cancellationToken = default);
    Task<List<Quiz>> GetPendingQuizzesReadyToLaunchAsync(DateTime currentTime, CancellationToken cancellationToken = default);
    Task<List<Quiz>> GetLaunchedQuizzesReadyToEndAsync(DateTime currentTime, int graceMinutes, CancellationToken cancellationToken = default);
    Task<bool> HasStudentSubmittedAsync(Guid quizId, Guid studentUserId, CancellationToken cancellationToken = default);
    Task<List<QuizSubmissionListProjection>> GetSubmissionsByQuizIdAsync(Guid quizId, CancellationToken cancellationToken = default);
    Task<QuizSubmissionDetailProjection?> GetSubmissionDetailAsync(Guid submissionId, CancellationToken cancellationToken = default);
    Task<CheatingReportProjection?> GetCheatingReportBySubmissionIdAsync(Guid submissionId, CancellationToken cancellationToken = default);
}
