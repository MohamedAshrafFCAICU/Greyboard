using FCAI.Greyboard.Domain.Entities.Classwork.Quiz.Enums;
using Greyboard.Domain.SharedKernel.Base;

namespace FCAI.Greyboard.Domain.Entities.Classwork.Quiz;

public class QuizQuestion : Entity<Guid>
{
    protected QuizQuestion() { }

    public static QuizQuestion Create(
        Guid quizId,
        int orderIndex,
        QuestionType questionType,
        decimal points,
        string questionText,
        string? attachmentPath = null,
        int? correctOptionIndex = null,
        int? numberOfOptions = null,
        string? correctAnswer = null)
    {
        return new QuizQuestion
        {
            Id = Guid.NewGuid(),
            QuizId = quizId,
            OrderIndex = orderIndex,
            QuestionType = questionType,
            Points = points,
            QuestionText = questionText,
            AttachmentPath = attachmentPath,
            CorrectOptionIndex = correctOptionIndex,
            NumberOfOptions = numberOfOptions,
            CorrectAnswer = correctAnswer
        };
    }

    #region Relationship

    public Guid QuizId { get; private set; }

    #endregion

    #region Question Data

    public int OrderIndex { get; private set; }
    public QuestionType QuestionType { get; private set; }
    public decimal Points { get; private set; }
    public string QuestionText { get; private set; } = string.Empty;
    public string? AttachmentPath { get; private set; }

    #endregion

    #region MCQ Specific

    public int? CorrectOptionIndex { get; private set; }
    public int? NumberOfOptions { get; private set; }

    #endregion

    #region Written Specific

    public string? CorrectAnswer { get; private set; }

    #endregion

    #region Navigation Properties

    public ICollection<QuestionOption> Options { get; set; } = [];

    #endregion

    #region Domain Behavior

    public bool IsCorrectMCQAnswer(int chosenIndex) =>
        QuestionType == QuestionType.MCQ && CorrectOptionIndex == chosenIndex;

    public void SetOrder(int orderIndex)
    {
        OrderIndex = orderIndex;
    }

    #endregion
}
