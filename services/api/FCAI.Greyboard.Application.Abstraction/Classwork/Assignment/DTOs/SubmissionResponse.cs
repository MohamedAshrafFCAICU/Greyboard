namespace Greyboard.Application.Abstractions.Classwork.DTOs;

public class SubmissionResponse
{
    public Guid Id { get; set; }
    public Guid AssignmentId { get; set; }
    public Guid StudentUserId { get; set; }
    public string Status { get; set; } = string.Empty;
    public bool IsLate { get; set; }
    public int? LateDurationMinutes { get; set; }
    public decimal? Grade { get; set; }
    public string? GradingStatus { get; set; }
    public DateTime? GradedAt { get; set; }
    public List<SubmissionAttachmentResponse> Attachments { get; set; } = [];
    public DateTime CreatedOn { get; set; }
}
