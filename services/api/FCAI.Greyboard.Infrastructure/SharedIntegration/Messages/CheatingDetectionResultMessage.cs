namespace Greyboard.Infrastructure.SharedIntegration.Messages;

public class CheatingDetectionResultMessage
{
    public Guid QuizSubmissionId { get; set; }
    public decimal RiskScore { get; set; }
    public string SuspiciousBehavior { get; set; } = string.Empty;
    public string DetectedObjects { get; set; } = string.Empty;
    public string ReportJson { get; set; } = string.Empty;
    public DateTime ProcessedAt { get; set; }
}
