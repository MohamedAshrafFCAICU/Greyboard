namespace Greyboard.Infrastructure.SharedIntegration.Messages;

public class PlagiarismResultMessage
{
    public Guid AssignmentSubmissionId { get; set; }
    public decimal Confidence { get; set; }
    public string Category { get; set; } = string.Empty;
    public decimal RiskScore { get; set; }
    public string ReportJson { get; set; } = string.Empty;
    public DateTime ProcessedAt { get; set; }
}
