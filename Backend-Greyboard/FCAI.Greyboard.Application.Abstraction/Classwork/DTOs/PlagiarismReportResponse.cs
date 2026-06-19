using System;

namespace Greyboard.Application.Abstractions.Classwork.DTOs;

public class PlagiarismReportResponse
{
    public Guid Id { get; set; }
    public Guid AssignmentSubmissionId { get; set; }
    public decimal Confidence { get; set; }
    public string Category { get; set; } = string.Empty;
    public decimal RiskScore { get; set; }
    public string ReportJson { get; set; } = string.Empty;
    public bool IsCheated { get; set; }
}
