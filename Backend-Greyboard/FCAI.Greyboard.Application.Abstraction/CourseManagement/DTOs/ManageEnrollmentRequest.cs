namespace Greyboard.Application.Abstractions.CourseManagement.DTOs;

public enum EnrollmentAction
{
    Remove = 0,
    AssignInstructor = 1
}

public class ManageEnrollmentRequest
{
    public Guid EnrollmentUserId { get; set; }
    public EnrollmentAction Action { get; set; }
}
