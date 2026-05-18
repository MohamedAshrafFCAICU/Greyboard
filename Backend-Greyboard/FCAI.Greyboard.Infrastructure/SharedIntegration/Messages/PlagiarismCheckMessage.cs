namespace Greyboard.Infrastructure.SharedIntegration.Messages;

public class PlagiarismCheckMessage
{
    public Guid AssignmentSubmissionId { get; set; }
    public Guid AssignmentId { get; set; }
    public Guid StudentUserId { get; set; }
    public List<string> FilePaths { get; set; } = [];
    public DateTime SubmittedAt { get; set; }
}
