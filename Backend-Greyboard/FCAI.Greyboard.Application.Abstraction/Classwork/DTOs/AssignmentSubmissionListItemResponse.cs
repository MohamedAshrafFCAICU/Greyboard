namespace Greyboard.Application.Abstractions.Classwork.DTOs;

public class AssignmentSubmissionListItemResponse
{
    public Guid SubmissionId { get; set; }
    public Guid StudentUserId { get; set; }
    public string StudentName { get; set; } = string.Empty;
    public string? StudentIdInCourse { get; set; }
    public DateTime SubmissionDate { get; set; }
    public bool IsCheated { get; set; }
    public decimal? Grade { get; set; }
    public string? GradingStatus { get; set; }
}
