namespace Greyboard.Infrastructure.SharedIntegration.Messages;

public class PlagiarismResultMessage
{
    public string AssignmentId { get; set; } = string.Empty;
    public string Status { get; set; } = string.Empty;
    public string? Error { get; set; }
    public DateTime ProcessedAt { get; set; }
    public int DurationMs { get; set; }
    public PlagiarismSummary Summary { get; set; } = new();
    public List<PlagiarismSubmissionResult> Submissions { get; set; } = [];
}

public class PlagiarismSummary
{
    public int TotalSubmissions { get; set; }
    public int TotalPairsAnalyzed { get; set; }
    public int SuspiciousPairsCount { get; set; }
    public int ClearPairsCount { get; set; }
    public decimal HighestScore { get; set; }
    public decimal AverageScore { get; set; }
}

public class PlagiarismSubmissionResult
{
    public Guid AssignmentSubmissionId { get; set; }
    public decimal Confidence { get; set; }
    public string Category { get; set; } = string.Empty;
    public bool IsCheated { get; set; }
    public decimal RiskScore { get; set; }
    public string ReportJson { get; set; } = string.Empty;
}
