using FCAI.Greyboard.Domain.Entities.Classwork.Assignment.Enums;
using FCAI.Greyboard.Domain.Entities.Classwork.Grade;
using Greyboard.Domain.SharedKernel.Base;

namespace FCAI.Greyboard.Domain.Entities.Classwork.Assignment;

public class Assignment : Entity<Guid>, IAggregateRoot
{
    protected Assignment() { }

    public static Assignment Create(
        Guid courseId,
        Guid createdByUserId,
        string title,
        DateTime dueDate,
        string? instructions = null,
        bool allowLateSubmission = false,
        decimal? latePenaltyPercentagePerDay = null,
        int? latePenaltyDurationDays = null,
        bool isAutoGraded = false,
        bool checkPlagiarism = false,
        decimal? plagiarismRiskThreshold = null)
    {
        return new Assignment
        {
            Id = Guid.NewGuid(),
            CourseId = courseId,
            CreatedByUserId = createdByUserId,
            Title = title,
            DueDate = dueDate,
            Instructions = instructions,
            AllowLateSubmission = allowLateSubmission,
            LatePenaltyPercentagePerDay = latePenaltyPercentagePerDay,
            LatePenaltyDurationDays = latePenaltyDurationDays,
            IsAutoGraded = isAutoGraded,
            CheckPlagiarism = checkPlagiarism,
            PlagiarismRiskThreshold = plagiarismRiskThreshold,
            Status = AssignmentStatus.Pending
        };
    }

    #region Relationships

    public Guid CourseId { get; private set; }
    public Guid CreatedByUserId { get; private set; }

    #endregion

    #region Assignment Info

    public string Title { get; private set; } = string.Empty;
    public DateTime DueDate { get; private set; }
    public string? Instructions { get; private set; }

    #endregion

    #region Late Submission Settings

    public bool AllowLateSubmission { get; private set; }
    public decimal? LatePenaltyPercentagePerDay { get; private set; }
    public int? LatePenaltyDurationDays { get; private set; }

    #endregion

    #region Grading & Detection Settings

    public bool IsAutoGraded { get; private set; }
    public bool CheckPlagiarism { get; private set; }
    public decimal? PlagiarismRiskThreshold { get; private set; }

    #endregion

    #region Status

    public AssignmentStatus Status { get; private set; } = AssignmentStatus.Pending;
    public PlagiarismCheckStatus PlagiarismCheckStatus { get; private set; } = PlagiarismCheckStatus.NotSent;

    #endregion

    #region Navigation Properties

    public ICollection<AssignmentAttachment> Attachments { get; set; } = [];
    public ICollection<AssignmentSubmission> Submissions { get; set; } = [];
    public GradeItem? GradeItem { get; set; }

    #endregion

    #region Domain Behavior

    public bool IsPastDue => DateTime.UtcNow > DueDate;

    public bool IsWithinLatePenaltyWindow =>
        AllowLateSubmission &&
        LatePenaltyDurationDays.HasValue &&
        DateTime.UtcNow > DueDate &&
        DateTime.UtcNow <= DueDate.AddDays(LatePenaltyDurationDays.Value);

    public void Launch()
    {
        Status = AssignmentStatus.Launched;
    }

    public void MarkPlagiarismCheckAsPending()
    {
        PlagiarismCheckStatus = PlagiarismCheckStatus.Pending;
    }

    public void MarkPlagiarismCheckAsCompleted()
    {
        PlagiarismCheckStatus = PlagiarismCheckStatus.Completed;
    }

    public void ResetPlagiarismCheckToNotSent()
    {
        PlagiarismCheckStatus = PlagiarismCheckStatus.NotSent;
    }

    public void UpdateDetails(
        string title,
        DateTime dueDate,
        string? instructions,
        bool allowLateSubmission,
        decimal? latePenaltyPercentagePerDay,
        int? latePenaltyDurationDays,
        bool isAutoGraded,
        bool checkPlagiarism,
        decimal? plagiarismRiskThreshold)
    {
        Title = title;
        DueDate = dueDate;
        Instructions = instructions;
        AllowLateSubmission = allowLateSubmission;
        LatePenaltyPercentagePerDay = latePenaltyPercentagePerDay;
        LatePenaltyDurationDays = latePenaltyDurationDays;
        IsAutoGraded = isAutoGraded;
        CheckPlagiarism = checkPlagiarism;
        PlagiarismRiskThreshold = plagiarismRiskThreshold;
    }

    #endregion
}
