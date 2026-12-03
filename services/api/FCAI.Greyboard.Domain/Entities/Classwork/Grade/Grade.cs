using FCAI.Greyboard.Domain.Entities.Classwork.Grade.Enums;
using Greyboard.Domain.SharedKernel.Base;

namespace FCAI.Greyboard.Domain.Entities.Classwork.Grade;

public class Grade : Entity<Guid>
{
    protected Grade() { }

    public static Grade Create(
        Guid gradeItemId,
        Guid studentUserId,
        decimal score,
        GradingStatus gradingStatus = GradingStatus.Pending,
        Guid? gradedByUserId = null)
    {
        return new Grade
        {
            Id = Guid.NewGuid(),
            GradeItemId = gradeItemId,
            StudentUserId = studentUserId,
            Score = score,
            GradingStatus = gradingStatus,
            GradedByUserId = gradedByUserId,
            GradedAt = gradedByUserId.HasValue ? DateTime.UtcNow : null
        };
    }

    #region Relationships

    public Guid GradeItemId { get; private set; }
    public Guid StudentUserId { get; private set; }
    public Guid? GradedByUserId { get; private set; }

    #endregion

    #region Grade Data

    public decimal Score { get; private set; }
    public GradingStatus GradingStatus { get; private set; } = GradingStatus.Pending;
    public DateTime? GradedAt { get; private set; }

    #endregion

    #region Domain Behavior

    public void UpdateScore(decimal score)
    {
        Score = score;
    }

    public void AssignGrade(decimal score, Guid gradedByUserId)
    {
        Score = score;
        GradedByUserId = gradedByUserId;
        GradedAt = DateTime.UtcNow;
        GradingStatus = GradingStatus.Graded;
    }

    public void MarkAsGraded()
    {
        GradingStatus = GradingStatus.Graded;
    }

    public void MarkAsPending()
    {
        GradingStatus = GradingStatus.Pending;
    }

    public void RestoreAsPending()
    {
        Restore();
        Score = 0;
        GradingStatus = GradingStatus.Pending;
        GradedAt = null;
        GradedByUserId = null;
    }

    #endregion
}
