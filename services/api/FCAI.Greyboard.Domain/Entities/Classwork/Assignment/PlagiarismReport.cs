using Greyboard.Domain.SharedKernel.Base;

namespace FCAI.Greyboard.Domain.Entities.Classwork.Assignment;

public class PlagiarismReport : Entity<Guid>
{
    protected PlagiarismReport() { }

    public static PlagiarismReport Create(
        Guid assignmentSubmissionId,
        decimal confidence,
        string category,
        decimal riskScore,
        string reportJson,
        bool isCheated = false)
    {
        return new PlagiarismReport
        {
            Id = Guid.NewGuid(),
            AssignmentSubmissionId = assignmentSubmissionId,
            Confidence = confidence,
            Category = category,
            RiskScore = riskScore,
            ReportJson = reportJson,
            IsCheated = isCheated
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
    public bool IsCheated { get; private set; }

    #endregion

    #region Domain Behavior

    public void UpdateReport(decimal confidence, string category, decimal riskScore, string reportJson, bool isCheated)
    {
        Confidence = confidence;
        Category = category;
        RiskScore = riskScore;
        ReportJson = reportJson;
        IsCheated = isCheated;
    }

    public void MarkAsCheated()
    {
        IsCheated = true;
    }

    public void MarkAsNotCheated()
    {
        IsCheated = false;
    }

    #endregion
}
