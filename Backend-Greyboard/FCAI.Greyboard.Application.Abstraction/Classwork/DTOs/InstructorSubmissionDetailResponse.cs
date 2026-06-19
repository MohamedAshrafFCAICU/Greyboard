using System;
using System.Collections.Generic;

namespace Greyboard.Application.Abstractions.Classwork.DTOs;

public class InstructorSubmissionDetailResponse
{
    public Guid SubmissionId { get; set; }
    public Guid StudentUserId { get; set; }
    public string StudentName { get; set; } = string.Empty;
    public string? StudentIdInCourse { get; set; }
    public string Status { get; set; } = string.Empty;
    public bool IsLate { get; set; }
    public int? LateDurationMinutes { get; set; }
    public decimal? Grade { get; set; }
    public DateTime? GradedAt { get; set; }
    public DateTime SubmissionDate { get; set; }
    public List<SubmissionAttachmentResponse> Attachments { get; set; } = [];
    public bool IsCheated { get; set; }
}
