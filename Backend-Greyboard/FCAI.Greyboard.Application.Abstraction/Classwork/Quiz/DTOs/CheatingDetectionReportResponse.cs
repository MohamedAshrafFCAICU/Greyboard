namespace Greyboard.Application.Abstractions.CourseManagement.DTOs;

public class CheatingDetectionReportResponse
{
    public Guid SubmissionId { get; set; }
    public string StudentFullName { get; set; } = string.Empty;
    public string? StudentIdInCourse { get; set; }
    public decimal RiskScore { get; set; }
    public string SuspiciousBehavior { get; set; } = string.Empty;
    public string DetectedObjects { get; set; } = string.Empty;
    public string ReportJson { get; set; } = string.Empty;
}
