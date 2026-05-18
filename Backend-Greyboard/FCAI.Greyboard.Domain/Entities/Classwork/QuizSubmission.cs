using Greyboard.Domain.Entities.Classwork.Enums;
using Greyboard.Domain.SharedKernel.Base;

namespace Greyboard.Domain.Entities.Classwork;

public class QuizSubmission : Entity<Guid>
{
    protected QuizSubmission() { }

    public static QuizSubmission Create(
        Guid quizId,
        Guid studentUserId)
    {
        return new QuizSubmission
        {
            Id = Guid.NewGuid(),
            QuizId = quizId,
            StudentUserId = studentUserId,
            Status = SubmissionStatus.Pending,
            SubmissionDateTime = DateTime.UtcNow
        };
    }

    #region Relationships

    public Guid QuizId { get; private set; }
    public Guid StudentUserId { get; private set; }

    #endregion

    #region Submission Data

    public DateTime SubmissionDateTime { get; private set; }
    public SubmissionStatus Status { get; private set; } = SubmissionStatus.Pending;

    #endregion

    #region Cheat Detection Video

    public string? VideoPath { get; private set; }
    public long? VideoSize { get; private set; }
    public TimeSpan? VideoDuration { get; private set; }

    #endregion

    #region Scoring

    public decimal? TotalScore { get; private set; }

    #endregion

    #region Navigation Properties

    public ICollection<QuestionAnswer> Answers { get; set; } = [];
    public CheatingDetectionReport? CheatingDetectionReport { get; set; }

    #endregion

    #region Domain Behavior

    public void Submit()
    {
        Status = SubmissionStatus.Submitted;
        SubmissionDateTime = DateTime.UtcNow;
    }

    public void AttachVideo(string videoPath, long videoSize, TimeSpan videoDuration)
    {
        VideoPath = videoPath;
        VideoSize = videoSize;
        VideoDuration = videoDuration;
    }

    public void SetTotalScore(decimal totalScore)
    {
        TotalScore = totalScore;
    }

    #endregion
}
