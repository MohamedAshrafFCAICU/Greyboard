namespace Greyboard.Application.Abstractions.Classwork.DTOs;

public class UpdateAssignmentRequest
{
    public string Title { get; set; } = string.Empty;
    public string? Instructions { get; set; }
    public DateTime DueDate { get; set; }
    public decimal MaxPoints { get; set; }
    public bool AllowLateSubmission { get; set; }
    public int? LatePenaltyDurationDays { get; set; }
    public decimal? LatePenaltyPercentagePerDay { get; set; }
    public bool CheckPlagiarism { get; set; }
    public decimal? PlagiarismRiskThreshold { get; set; }
    public bool IsAutoGraded { get; set; }
    public List<Guid>? RemoveAttachmentIds { get; set; }
}
