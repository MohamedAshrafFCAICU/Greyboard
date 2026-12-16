namespace Greyboard.Application.Abstractions.Classwork.DTOs;

public class AssignmentDetailResponse
{
    public Guid Id { get; set; }
    public string Title { get; set; } = string.Empty;
    public string? Instructions { get; set; }
    public decimal MaxPoints { get; set; }
    public DateTime DueDate { get; set; }
    public string Status { get; set; } = string.Empty;
    public bool AllowLateSubmission { get; set; }
    public decimal? LatePenaltyPercentagePerDay { get; set; }
    public int? LatePenaltyDurationDays { get; set; }
    public bool CheckPlagiarism { get; set; }
    public decimal? PlagiarismRiskThreshold { get; set; }
    public bool IsAutoGraded { get; set; }
    public bool IsPublished { get; set; }
    public int SubmissionCount { get; set; }
    public List<AssignmentAttachmentResponse> Attachments { get; set; } = [];
    public DateTime CreatedOn { get; set; }
}
