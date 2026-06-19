using Greyboard.Domain.Entities.Classwork;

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
    public int AttachmentCount { get; set; }
    public int SubmissionCount { get; set; }
    public DateTime CreatedOn { get; set; }

    public static AssignmentListItemResponse FromEntity(Assignment assignment)
    {
        return new AssignmentListItemResponse
        {
            Id = assignment.Id,
            Title = assignment.Title,
            MaxPoints = assignment.MaxPoints,
            DueDate = assignment.DueDate,
            Status = assignment.Status.ToString(),
            AllowLateSubmission = assignment.AllowLateSubmission,
            CheckPlagiarism = assignment.CheckPlagiarism,
            IsAutoGraded = assignment.IsAutoGraded,
            AttachmentCount = assignment.Attachments?.Count(a => !a.IsDeleted) ?? 0,
            SubmissionCount = assignment.Submissions?.Count(s => !s.IsDeleted) ?? 0,
            CreatedOn = assignment.CreatedOn
        };
    }
}
