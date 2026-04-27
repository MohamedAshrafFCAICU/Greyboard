namespace Greyboard.Application.Abstractions.CourseManagement.DTOs;

public class JoinCourseRequest
{
    public string? GeneratedCode { get; set; }
    public Guid? CourseId { get; set; }
    public string? StudentIdInCourse { get; set; }
}
