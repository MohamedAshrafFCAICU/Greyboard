using Greyboard.Domain.Entities.CourseManagement.Enums;

namespace Greyboard.Application.Abstractions.CourseManagement.DTOs;

public class UpdateCourseRequest
{
    public string CourseName { get; set; } = string.Empty;
    public string? CourseCode { get; set; }
    public string? Description { get; set; }
    public string? CoverImageUrl { get; set; }
    public CourseVisibility Visibility { get; set; }
    public int? MaxStudents { get; set; }
    public bool AllowWaitlist { get; set; }
    public bool? AllowDownloads { get; set; }
    public bool? RestrictToSingleDevice { get; set; }
    public string? SpecifiedDomain { get; set; }
    public StudentIdGenerationType IdGenType { get; set; }
    public string? CoursePolicy { get; set; }
    public string? GradingPolicy { get; set; }
}
