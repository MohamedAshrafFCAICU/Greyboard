using Greyboard.Application.Abstractions.CourseManagement.Enums;
using Greyboard.Domain.Entities.CourseManagement;
using Greyboard.Domain.Entities.CourseManagement.Enums;

namespace Greyboard.Application.Abstractions.CourseManagement.DTOs;

public class GetCourseResponse
{
    public Guid CourseId { get; set; }
    public string CourseName { get; set; } = string.Empty;
    public string? CourseCode { get; set; }
    public string? Description { get; set; }
    public string? CoverImageUrl { get; set; }
    public int? MaxStudents { get; set; }
    public string? SpecifiedDomain { get; set; }
    public string GeneratedCode { get; set; } = string.Empty;
    public string? CoursePolicy { get; set; }
    public string? GradingPolicy { get; set; }
    public int NumberOfStudentsEnrolled { get; set; }
    public bool AllowWaitlist { get; set; }
    public CourseVisibility Visibility { get; set; }
    public string UserRole { get; set; } = string.Empty;
    public string? StudentIdInCourse { get; set; }

    public static GetCourseResponse FromCourse(Course course, CourseUserRole userRole, string? studentIdInCourse = null)
    {
        return new GetCourseResponse
        {
            CourseId = course.Id,
            CourseName = course.CourseName,
            CourseCode = course.CourseCode,
            Description = course.Description,
            CoverImageUrl = course.CoverImageUrl,
            MaxStudents = course.MaxStudents,
            SpecifiedDomain = course.SpecifiedDomain,
            GeneratedCode = course.GeneratedCode,
            CoursePolicy = course.CoursePolicy,
            GradingPolicy = course.GradingPolicy,
            NumberOfStudentsEnrolled = course.NumberOfStudentsEnrolled,
            AllowWaitlist = course.AllowWaitlist,
            Visibility = course.Visibility,
            UserRole = userRole.ToString(),
            StudentIdInCourse = studentIdInCourse
        };
    }
}
