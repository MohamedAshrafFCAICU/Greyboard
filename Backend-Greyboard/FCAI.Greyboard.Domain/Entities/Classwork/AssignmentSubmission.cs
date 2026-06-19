using Greyboard.Domain.Entities.Classwork.Enums;
using Greyboard.Domain.SharedKernel.Base;

namespace Greyboard.Domain.Entities.Classwork;

public class AssignmentSubmission : Entity<Guid>
{
    protected AssignmentSubmission() { }

    public static AssignmentSubmission Create(
        Guid assignmentId,
        Guid studentUserId)
    {
        return new AssignmentSubmission
        {
            Id = Guid.NewGuid(),
            AssignmentId = assignmentId,
            StudentUserId = studentUserId,
            Status = SubmissionStatus.Pending,
            IsLate = false
        };
    }

    #region Relationships

    public Guid AssignmentId { get; private set; }
    public Guid StudentUserId { get; private set; }

    #endregion

    #region Submission Data

    public SubmissionStatus Status { get; private set; } = SubmissionStatus.Pending;
    public bool IsLate { get; private set; }
    public int? LateDurationMinutes { get; private set; }

    #endregion

    #region Grading

    public decimal? Grade { get; private set; }
    public Guid? GradedByUserId { get; private set; }
    public DateTime? GradedAt { get; private set; }

    #endregion

    #region Navigation Properties

    public ICollection<AssignmentSubmissionAttachment> Attachments { get; set; } = [];
    public PlagiarismReport? PlagiarismReport { get; set; }

    #endregion

    #region Domain Behavior

    public void Submit(DateTime dueDate, bool allowLate, int? latePenaltyDurationDays)
    {
        Status = SubmissionStatus.Submitted;

        if (DateTime.UtcNow > dueDate)
        {
            IsLate = true;
            LateDurationMinutes = (int)(DateTime.UtcNow - dueDate).TotalMinutes;
        }
    }

    public void MarkAsMissing()
    {
        Status = SubmissionStatus.Missing;
        IsLate = false;
        LateDurationMinutes = null;
    }

    public void AssignGrade(decimal grade, Guid gradedByUserId)
    {
        Grade = grade;
        GradedByUserId = gradedByUserId;
        GradedAt = DateTime.UtcNow;
    }

    #endregion
}
