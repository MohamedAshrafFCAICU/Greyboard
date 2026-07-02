namespace Greyboard.Application.Abstractions.CourseManagement.DTOs;

public enum EnrollmentResponse
{
    Reject = 0,
    Accept = 1
}

public class RespondToEnrollmentRequest
{
    public Guid EnrollmentUserId { get; set; }
    public EnrollmentResponse Response { get; set; }
}
