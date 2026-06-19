using Greyboard.Domain.SharedKernel.Base;

namespace Greyboard.Domain.Entities.Classwork;

public class Grade : Entity<Guid>
{
    protected Grade() { }

    public static Grade Create(
        Guid gradeItemId,
        Guid studentUserId,
        decimal score)
    {
        return new Grade
        {
            Id = Guid.NewGuid(),
            GradeItemId = gradeItemId,
            StudentUserId = studentUserId,
            Score = score
        };
    }

    #region Relationships

    public Guid GradeItemId { get; private set; }
    public Guid StudentUserId { get; private set; }

    #endregion

    #region Grade Data

    public decimal Score { get; private set; }

    #endregion

    #region Domain Behavior

    public void UpdateScore(decimal score)
    {
        Score = score;
    }

    #endregion
}
