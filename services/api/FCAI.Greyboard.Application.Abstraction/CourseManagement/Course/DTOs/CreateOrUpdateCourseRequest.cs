using Greyboard.Domain.Entities.CourseManagement.Enums;

namespace Greyboard.Application.Abstractions.CourseManagement.DTOs;

public class CreateOrUpdateCourseRequest
{
    public string CourseName { get; set; } = string.Empty;
    public string? CourseCode { get; set; }
    public string? Description { get; set; }
    public int? MaxStudents { get; set; }
    public string? SpecifiedDomain { get; set; }
    public string? CoursePolicy { get; set; }
    public string? GradingPolicy { get; set; }
    public StudentIdGenerationType IdGenType { get; set; } = StudentIdGenerationType.Manual;
    public bool AllowWaitlist { get; set; }
    public bool? AllowDownloads { get; set; }
    public bool? RestrictToSingleDevice { get; set; }
    public CourseVisibility Visibility { get; set; } = CourseVisibility.Private;
    public string? CoverImageUrl { get; set; }
}
