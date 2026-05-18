using Greyboard.Domain.Entities.Classwork.Enums;
using Greyboard.Domain.SharedKernel.Base;

namespace Greyboard.Domain.Entities.Classwork;

public class Assignment : Entity<Guid>, IAggregateRoot
{
    protected Assignment() { }

    public static Assignment Create(
        Guid courseId,
        Guid createdByUserId,
        string title,
        decimal maxPoints,
        DateTime dueDate,
        string? instructions = null,
        bool allowLateSubmission = false,
        decimal? latePenaltyPercentagePerDay = null,
        TimeSpan? latePenaltyDuration = null,
        bool isAutoGraded = false,
        bool checkPlagiarism = false)
    {
        return new Assignment
        {
            Id = Guid.NewGuid(),
            CourseId = courseId,
            CreatedByUserId = createdByUserId,
            Title = title,
            MaxPoints = maxPoints,
            DueDate = dueDate,
            Instructions = instructions,
            AllowLateSubmission = allowLateSubmission,
            LatePenaltyPercentagePerDay = latePenaltyPercentagePerDay,
            LatePenaltyDuration = latePenaltyDuration,
            IsAutoGraded = isAutoGraded,
            CheckPlagiarism = checkPlagiarism,
            Status = AssignmentStatus.Pending
        };
    }

    #region Relationships

    public Guid CourseId { get; private set; }
    public Guid CreatedByUserId { get; private set; }

    #endregion

    #region Assignment Info

    public string Title { get; private set; } = string.Empty;
    public decimal MaxPoints { get; private set; }
    public DateTime DueDate { get; private set; }
    public string? Instructions { get; private set; }

    #endregion

    #region Late Submission Settings

    public bool AllowLateSubmission { get; private set; }
    public decimal? LatePenaltyPercentagePerDay { get; private set; }
    public TimeSpan? LatePenaltyDuration { get; private set; }

    #endregion

    #region Grading & Detection Settings

    public bool IsAutoGraded { get; private set; }
    public bool CheckPlagiarism { get; private set; }

    #endregion

    #region Status

    public AssignmentStatus Status { get; private set; } = AssignmentStatus.Pending;

    #endregion

    #region Navigation Properties

    public ICollection<AssignmentAttachment> Attachments { get; set; } = [];
    public ICollection<AssignmentSubmission> Submissions { get; set; } = [];

    #endregion

    #region Domain Behavior

    public bool IsPastDue => DateTime.UtcNow > DueDate;

    public bool IsWithinLatePenaltyWindow =>
        AllowLateSubmission &&
        LatePenaltyDuration.HasValue &&
        DateTime.UtcNow > DueDate &&
        DateTime.UtcNow <= DueDate.Add(LatePenaltyDuration.Value);

    public void Launch()
    {
        Status = AssignmentStatus.Launched;
    }

    public void UpdateDetails(
        string title,
        decimal maxPoints,
        DateTime dueDate,
        string? instructions,
        bool allowLateSubmission,
        decimal? latePenaltyPercentagePerDay,
        TimeSpan? latePenaltyDuration,
        bool isAutoGraded,
        bool checkPlagiarism)
    {
        Title = title;
        MaxPoints = maxPoints;
        DueDate = dueDate;
        Instructions = instructions;
        AllowLateSubmission = allowLateSubmission;
        LatePenaltyPercentagePerDay = latePenaltyPercentagePerDay;
        LatePenaltyDuration = latePenaltyDuration;
        IsAutoGraded = isAutoGraded;
        CheckPlagiarism = checkPlagiarism;
    }

    #endregion
}
