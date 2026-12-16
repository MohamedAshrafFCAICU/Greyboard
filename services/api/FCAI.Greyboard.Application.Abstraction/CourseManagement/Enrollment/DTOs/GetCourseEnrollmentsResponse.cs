namespace Greyboard.Application.Abstractions.CourseManagement.DTOs;

public class CourseEnrollmentItemResponse
{
    public Guid UserId { get; set; }
    public string FirstName { get; set; } = string.Empty;
    public string LastName { get; set; } = string.Empty;
    public string Email { get; set; } = string.Empty;
    public string? ProfilePicUrl { get; set; }
    public string? StudentIdInCourse { get; set; }
    public string Role { get; set; } = string.Empty;
    public DateTime EnrollmentRequestedAt { get; set; }
    public string? BoundDeviceName { get; set; }
    public string? BoundDevicePlatform { get; set; }
    public DateTime? DeviceBoundAt { get; set; }
    public bool HasBoundDevice => DeviceBoundAt.HasValue || !string.IsNullOrEmpty(BoundDeviceName);
}

public class GetCourseEnrollmentsResponse
{
    public int NumberOfStudents { get; set; }
    public List<CourseEnrollmentItemResponse> Enrollments { get; set; } = [];
}
