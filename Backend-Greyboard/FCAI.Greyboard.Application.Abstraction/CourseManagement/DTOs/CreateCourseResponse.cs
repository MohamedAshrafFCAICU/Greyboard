using Greyboard.Domain.Entities.CourseManagement;

namespace Greyboard.Application.Abstractions.CourseManagement.DTOs;

public class CreateCourseResponse
{
    public Guid CourseId { get; set; }
    public string CourseName { get; set; } = string.Empty;
    public string GeneratedCode { get; set; } = string.Empty;

    public static CreateCourseResponse FromCourse(Course course)
    {
        return new CreateCourseResponse
        {
            CourseId = course.Id,
            CourseName = course.CourseName,
            GeneratedCode = course.GeneratedCode
        };
    }
}
