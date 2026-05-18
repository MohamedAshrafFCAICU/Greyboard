using Greyboard.Domain.Entities.Classwork;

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
    public int SubmissionCount { get; set; }
    public List<AssignmentAttachmentResponse> Attachments { get; set; } = [];
    public DateTime CreatedOn { get; set; }

    public static AssignmentDetailResponse FromEntity(Assignment assignment)
    {
        return new AssignmentDetailResponse
        {
            Id = assignment.Id,
            Title = assignment.Title,
            Instructions = assignment.Instructions,
            MaxPoints = assignment.MaxPoints,
            DueDate = assignment.DueDate,
            Status = assignment.Status.ToString(),
            AllowLateSubmission = assignment.AllowLateSubmission,
            LatePenaltyPercentagePerDay = assignment.LatePenaltyPercentagePerDay,
            LatePenaltyDurationDays = assignment.LatePenaltyDurationDays,
            CheckPlagiarism = assignment.CheckPlagiarism,
            PlagiarismRiskThreshold = assignment.PlagiarismRiskThreshold,
            IsAutoGraded = assignment.IsAutoGraded,
            SubmissionCount = assignment.Submissions?.Count(s => !s.IsDeleted) ?? 0,
            Attachments = assignment.Attachments?
                .Where(a => !a.IsDeleted)
                .Select(AssignmentAttachmentResponse.FromEntity)
                .ToList() ?? [],
            CreatedOn = assignment.CreatedOn
        };
    }
}
