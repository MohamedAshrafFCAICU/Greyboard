namespace Greyboard.Application.Abstractions.Classwork.DTOs;

public class AssignmentListItemResponse
{
    public Guid Id { get; set; }
    public string Title { get; set; } = string.Empty;
    public decimal MaxPoints { get; set; }
    public DateTime DueDate { get; set; }
    public string Status { get; set; } = string.Empty;
    public bool AllowLateSubmission { get; set; }
    public bool CheckPlagiarism { get; set; }
    public bool IsAutoGraded { get; set; }
    public bool IsPublished { get; set; }
    public int AttachmentCount { get; set; }
    public int SubmissionCount { get; set; }
    public DateTime CreatedOn { get; set; }
}
