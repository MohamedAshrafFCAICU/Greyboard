using Greyboard.Domain.SharedKernel.Base;

namespace FCAI.Greyboard.Domain.Entities.Classwork.Quiz;

public class QuestionOption : Entity<Guid>
{
    protected QuestionOption() { }

    public static QuestionOption Create(
        Guid quizQuestionId,
        int orderIndex,
        string optionText,
        bool isCorrect)
    {
        return new QuestionOption
        {
            Id = Guid.NewGuid(),
            QuizQuestionId = quizQuestionId,
            OrderIndex = orderIndex,
            OptionText = optionText,
            IsCorrect = isCorrect
        };
    }

    #region Relationship

    public Guid QuizQuestionId { get; private set; }

    #endregion

    #region Option Data

    public int OrderIndex { get; private set; }
    public string OptionText { get; private set; } = string.Empty;
    public bool IsCorrect { get; private set; }

    #endregion
}
