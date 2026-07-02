using Greyboard.Domain.Entities.CourseManagement;
using Greyboard.Domain.Entities.CourseManagement.Enums;

namespace Greyboard.Application.Abstractions.CourseManagement.DTOs;

public class JoinCourseResponse
{
    public Guid CourseId { get; set; }
    public string CourseName { get; set; } = string.Empty;
    public string Status { get; set; } = string.Empty;
    public string? StudentIdInCourse { get; set; }

    public static JoinCourseResponse FromEnrollment(Course course, CourseEnrollment enrollment)
    {
        return new JoinCourseResponse
        {
            CourseId = course.Id,
            CourseName = course.CourseName,
            Status = enrollment.EnrollmentStatus == EnrollmentStatus.Accepted ? "Enrolled" : "Waitlisted",
            StudentIdInCourse = enrollment.StudentIdInCourse
        };
    }
}
