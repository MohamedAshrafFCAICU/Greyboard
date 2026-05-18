using Greyboard.Domain.SharedKernel.Base;

namespace Greyboard.Domain.Entities.Classwork;

public class PlagiarismReport : Entity<Guid>
{
    protected PlagiarismReport() { }

    public static PlagiarismReport Create(
        Guid assignmentSubmissionId,
        decimal confidence,
        string category,
        decimal riskScore,
        string reportJson)
    {
        return new PlagiarismReport
        {
            Id = Guid.NewGuid(),
            AssignmentSubmissionId = assignmentSubmissionId,
            Confidence = confidence,
            Category = category,
            RiskScore = riskScore,
            ReportJson = reportJson
        };
    }

    #region Relationship

    public Guid AssignmentSubmissionId { get; private set; }

    #endregion

    #region Report Data

    public decimal Confidence { get; private set; }
    public string Category { get; private set; } = string.Empty;
    public decimal RiskScore { get; private set; }
    public string ReportJson { get; private set; } = string.Empty;

    #endregion

    #region Domain Behavior

    public void UpdateReport(decimal confidence, string category, decimal riskScore, string reportJson)
    {
        Confidence = confidence;
        Category = category;
        RiskScore = riskScore;
        ReportJson = reportJson;
    }

    #endregion
}
