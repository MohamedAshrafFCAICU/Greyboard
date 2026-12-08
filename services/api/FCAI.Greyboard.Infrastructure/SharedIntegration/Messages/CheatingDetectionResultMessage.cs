namespace Greyboard.Infrastructure.SharedIntegration.Messages;

public class CheatingDetectionResultMessage
{
    public Guid QuizSubmissionId { get; set; }
    public decimal RiskScore { get; set; }
    public string SuspiciousBehavior { get; set; } = string.Empty;
    public string DetectedObjects { get; set; } = string.Empty;
    public string ReportJson { get; set; } = string.Empty;
    public DateTime ProcessedAt { get; set; }
    public List<ViolationCapturePayload> ViolationCaptures { get; set; } = [];
}

public class ViolationCapturePayload
{
    public string FileName { get; set; } = string.Empty;
    public string Base64Content { get; set; } = string.Empty;
}
