namespace Greyboard.Infrastructure.SharedIntegration.Messages;

public class SubmissionObject
{
    public Guid SubmissionId { get; set; }
    public string Path { get; set; } = string.Empty;
    public List<string> FilePaths { get; set; } = [];
    public string? StudentIdInCourse { get; set; }
    public string FileExtension { get; set; } = string.Empty;
}

public class PlagiarismCheckOptions
{
    public decimal RiskThreshold { get; set; }
    public string Language { get; set; } = "en";
}

public class PlagiarismCheckMessage
{
    public Guid AssignmentId { get; set; }
    public List<SubmissionObject> SubmissionObjects { get; set; } = [];
    public PlagiarismCheckOptions Options { get; set; } = new();
    public DateTime RequestedAt { get; set; }
}
