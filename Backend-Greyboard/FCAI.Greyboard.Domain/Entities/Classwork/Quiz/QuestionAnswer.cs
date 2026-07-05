using Greyboard.Domain.SharedKernel.Base;

namespace FCAI.Greyboard.Domain.Entities.Classwork.Quiz;

public class QuestionAnswer : Entity<Guid>
{
    protected QuestionAnswer() { }

    public static QuestionAnswer Create(
        Guid quizSubmissionId,
        Guid quizQuestionId,
        int? chosenOptionIndex = null,
        string? textAnswer = null)
    {
        return new QuestionAnswer
        {
            Id = Guid.NewGuid(),
            QuizSubmissionId = quizSubmissionId,
            QuizQuestionId = quizQuestionId,
            ChosenOptionIndex = chosenOptionIndex,
            TextAnswer = textAnswer
        };
    }

    #region Relationships

    public Guid QuizSubmissionId { get; private set; }
    public Guid QuizQuestionId { get; private set; }

    #endregion

    #region MCQ Answer

    public int? ChosenOptionIndex { get; private set; }

    #endregion

    #region Written Answer

    public string? TextAnswer { get; private set; }

    #endregion

    #region Grading

    public decimal? Score { get; private set; }
    public bool? IsCorrect { get; private set; }

    #endregion

    #region Domain Behavior

    public void GradeAnswer(decimal score, bool isCorrect)
    {
        Score = score;
        IsCorrect = isCorrect;
    }

    #endregion
}
