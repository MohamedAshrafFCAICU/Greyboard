using Greyboard.Domain.SharedKernel.Base;

namespace FCAI.Greyboard.Domain.Entities.Classwork.Quiz;

public class CheatingDetectionReport : Entity<Guid>
{
    protected CheatingDetectionReport() { }

    public static CheatingDetectionReport Create(
        Guid quizSubmissionId,
        decimal riskScore,
        string suspiciousBehavior,
        string detectedObjects,
        string reportJson)
    {
        return new CheatingDetectionReport
        {
            Id = Guid.NewGuid(),
            QuizSubmissionId = quizSubmissionId,
            RiskScore = riskScore,
            SuspiciousBehavior = suspiciousBehavior,
            DetectedObjects = detectedObjects,
            ReportJson = reportJson
        };
    }

    #region Relationship

    public Guid QuizSubmissionId { get; private set; }

    #endregion

    #region Report Data

    public decimal RiskScore { get; private set; }
    public string SuspiciousBehavior { get; private set; } = string.Empty;
    public string DetectedObjects { get; private set; } = string.Empty;
    public string ReportJson { get; private set; } = string.Empty;

    #endregion

    #region Domain Behavior

    public void UpdateReport(decimal riskScore, string suspiciousBehavior, string detectedObjects, string reportJson)
    {
        RiskScore = riskScore;
        SuspiciousBehavior = suspiciousBehavior;
        DetectedObjects = detectedObjects;
        ReportJson = reportJson;
    }

    #endregion
}
