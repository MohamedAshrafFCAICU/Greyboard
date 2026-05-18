using Greyboard.Domain.Entities.Classwork;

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
    public DateTime? GradedAt { get; set; }
    public List<SubmissionAttachmentResponse> Attachments { get; set; } = [];
    public DateTime CreatedOn { get; set; }

    public static SubmissionResponse FromEntity(AssignmentSubmission submission)
    {
        return new SubmissionResponse
        {
            Id = submission.Id,
            AssignmentId = submission.AssignmentId,
            StudentUserId = submission.StudentUserId,
            Status = submission.Status.ToString(),
            IsLate = submission.IsLate,
            LateDurationMinutes = submission.LateDurationMinutes,
            Grade = submission.Grade,
            GradedAt = submission.GradedAt,
            Attachments = submission.Attachments?
                .Where(a => !a.IsDeleted)
                .Select(SubmissionAttachmentResponse.FromEntity)
                .ToList() ?? [],
            CreatedOn = submission.CreatedOn
        };
    }
}
