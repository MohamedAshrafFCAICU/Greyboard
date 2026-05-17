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
}

public class GetCourseEnrollmentsResponse
{
    public int NumberOfStudents { get; set; }
    public List<CourseEnrollmentItemResponse> Enrollments { get; set; } = [];
}
