namespace Greyboard.Application.Abstractions.CourseManagement.DTOs;

public class JoinCourseRequest
{
    public string? GeneratedCode { get; set; }
    public Guid? CourseId { get; set; }
    public string? StudentIdInCourse { get; set; }
    public string? DeviceId { get; set; }
    public string? DeviceName { get; set; }
    public string? DevicePlatform { get; set; }
}
