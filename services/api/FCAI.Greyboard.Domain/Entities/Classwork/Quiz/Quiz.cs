using FCAI.Greyboard.Domain.Entities.Classwork.Grade;
using FCAI.Greyboard.Domain.Entities.Classwork.Quiz.Enums;
using Greyboard.Domain.SharedKernel.Base;

namespace FCAI.Greyboard.Domain.Entities.Classwork.Quiz;

public class Quiz : Entity<Guid>, IAggregateRoot
{
    public const int GraceMinutes = 1;

    protected Quiz() { }

    public static Quiz Create(
        Guid courseId,
        Guid createdByUserId,
        string title,
        DateTime startDateTime,
        int durationMinutes,
        QuizType quizType,
        string? description = null,
        bool randomizeQuestions = false,
        bool showCorrectAnswers = false,
        bool enableAutoGradingForWrittenQuestions = false,
        bool enableCheatDetection = false)
    {
        return new Quiz
        {
            Id = Guid.NewGuid(),
            CourseId = courseId,
            CreatedByUserId = createdByUserId,
            Title = title,
            Description = description,
            StartDateTime = startDateTime,
            DurationMinutes = durationMinutes,
            NumberOfQuestions = 0,
            QuizType = quizType,
            RandomizeQuestions = randomizeQuestions,
            ShowCorrectAnswers = showCorrectAnswers,
            EnableAutoGradingForWrittenQuestions = enableAutoGradingForWrittenQuestions,
            EnableCheatDetection = enableCheatDetection,
            Status = QuizStatus.Pending
        };
    }

    #region Relationships

    public Guid CourseId { get; private set; }
    public Guid CreatedByUserId { get; private set; }

    #endregion

    #region Quiz Info

    public string Title { get; private set; } = string.Empty;
    public string? Description { get; private set; }
    public DateTime StartDateTime { get; private set; }
    public int DurationMinutes { get; private set; }
    public int NumberOfQuestions { get; private set; }

    #endregion

    #region Settings

    public QuizType QuizType { get; private set; }
    public bool RandomizeQuestions { get; private set; }
    public bool ShowCorrectAnswers { get; private set; }
    public bool EnableAutoGradingForWrittenQuestions { get; private set; }
    public bool EnableCheatDetection { get; private set; }

    #endregion

    #region Status

    public QuizStatus Status { get; private set; } = QuizStatus.Pending;

    #endregion

    #region Aggregated Risk

    public decimal? RiskScore { get; private set; }

    #endregion

    #region Navigation Properties

    public ICollection<QuizQuestion> Questions { get; set; } = [];
    public ICollection<QuizSubmission> Submissions { get; set; } = [];
    public GradeItem? GradeItem { get; set; }

    #endregion

    #region Domain Behavior

    public DateTime EndDateTime => StartDateTime.AddMinutes(DurationMinutes);
    public DateTime DeadlineWithGrace => StartDateTime.AddMinutes(DurationMinutes + GraceMinutes);
    public bool IsActive => Status == QuizStatus.Launched && DateTime.UtcNow >= StartDateTime && DateTime.UtcNow <= DeadlineWithGrace;
    public bool HasEnded => DateTime.UtcNow > DeadlineWithGrace || Status == QuizStatus.Ended;

    public void IncrementQuestionCount() => NumberOfQuestions++;

    public void DecrementQuestionCount()
    {
        if (NumberOfQuestions > 0)
            NumberOfQuestions--;
    }

    public void UpdateRiskScore(decimal riskScore)
    {
        RiskScore = riskScore;
    }

    public void UpdateDetails(
        string title,
        string? description,
        DateTime startDateTime,
        int durationMinutes,
        QuizType quizType,
        bool randomizeQuestions,
        bool showCorrectAnswers,
        bool enableAutoGradingForWrittenQuestions,
        bool enableCheatDetection)
    {
        Title = title;
        Description = description;
        StartDateTime = startDateTime;
        DurationMinutes = durationMinutes;
        QuizType = quizType;
        RandomizeQuestions = randomizeQuestions;
        ShowCorrectAnswers = showCorrectAnswers;
        EnableAutoGradingForWrittenQuestions = enableAutoGradingForWrittenQuestions;
        EnableCheatDetection = enableCheatDetection;
    }

    public void SetNumberOfQuestions(int count)
    {
        NumberOfQuestions = count;
    }

    public void Launch()
    {
        Status = QuizStatus.Launched;
    }

    public void End()
    {
        Status = QuizStatus.Ended;
    }

    public void RecalculateStatus(DateTime utcNow)
    {
        if (utcNow < StartDateTime)
            Status = QuizStatus.Pending;
        else if (utcNow <= DeadlineWithGrace)
            Status = QuizStatus.Launched;
        else
            Status = QuizStatus.Ended;
    }

    public void ClearQuestions()
    {
        Questions.Clear();
    }

    #endregion
}
