using Greyboard.Domain.Entities.CourseManagement.Enums;

namespace Greyboard.Domain.Entities.CourseManagement;

public class CourseEnrollment
{
    protected CourseEnrollment() { }

    public static CourseEnrollment Create(
        Guid courseId,
        Guid userId,
        string? studentIdInCourse = null)
    {
        return new CourseEnrollment
        {
            CourseId = courseId,
            UserId = userId,
            StudentIdInCourse = studentIdInCourse,
            EnrollmentStatus = EnrollmentStatus.Pending,
            Role = CourseRole.Student
        };
    }

    public static CourseEnrollment CreateInstructorAssignment(
        Guid courseId,
        Guid userId,
        Guid assignedById)
    {
        return new CourseEnrollment
        {
            CourseId = courseId,
            UserId = userId,
            EnrollmentStatus = EnrollmentStatus.Accepted,
            Role = CourseRole.Instructor,
            RespondedAt = DateTime.UtcNow,
            RespondedById = assignedById
        };
    }

    #region Composite Key

    public Guid CourseId { get; private set; }
    public Guid UserId { get; private set; }

    #endregion

    #region Enrollment Data

    public string? StudentIdInCourse { get; private set; }
    public EnrollmentStatus EnrollmentStatus { get; private set; } = EnrollmentStatus.Pending;
    public CourseRole Role { get; private set; } = CourseRole.Student;

    #endregion

    #region Response

    public DateTime? RespondedAt { get; private set; }
    public Guid? RespondedById { get; private set; }
    public string? RejectionReason { get; private set; }

    #endregion

    #region Device Binding

    public string? BoundDeviceId { get; private set; }
    public string? BoundDeviceName { get; private set; }
    public string? BoundDevicePlatform { get; private set; }
    public DateTime? DeviceBoundAt { get; private set; }

    #endregion

    #region Audit Properties

    public string CreatedBy { get; set; } = string.Empty;
    public DateTime CreatedOn { get; set; }
    public string? LastModifiedBy { get; set; }
    public DateTime? LastModifiedOn { get; set; }
    public bool IsDeleted { get; set; }
    public DateTime? DeletedOn { get; set; }
    public string? DeletedBy { get; set; }

    #endregion

    #region Domain Behavior

    public void Accept(Guid respondedById)
    {
        EnrollmentStatus = EnrollmentStatus.Accepted;
        RespondedAt = DateTime.UtcNow;
        RespondedById = respondedById;
        RejectionReason = null;
    }

    public void Reject(Guid respondedById, string? reason = null)
    {
        EnrollmentStatus = EnrollmentStatus.Rejected;
        RespondedAt = DateTime.UtcNow;
        RespondedById = respondedById;
        RejectionReason = reason;
    }

    public void Leave()
    {
        EnrollmentStatus = EnrollmentStatus.Left;
    }

    public void Remove(Guid removedById)
    {
        IsDeleted = true;
        DeletedOn = DateTime.UtcNow;
        DeletedBy = removedById.ToString();
    }

    public void PromoteToInstructor()
    {
        Role = CourseRole.Instructor;
    }

    public void SetStudentId(string? studentId)
    {
        StudentIdInCourse = studentId;
    }

    public void BindDevice(string deviceId, string? deviceName, string? platform)
    {
        if (string.IsNullOrWhiteSpace(deviceId))
            return;

        BoundDeviceId = deviceId.Trim();
        BoundDeviceName = string.IsNullOrWhiteSpace(deviceName) ? null : deviceName.Trim();
        BoundDevicePlatform = string.IsNullOrWhiteSpace(platform) ? null : platform.Trim();
        DeviceBoundAt = DateTime.UtcNow;
    }

    public void ResetBoundDevice()
    {
        BoundDeviceId = null;
        BoundDeviceName = null;
        BoundDevicePlatform = null;
        DeviceBoundAt = null;
    }

    public void Restore(string? newStudentId = null)
    {
        IsDeleted = false;
        DeletedOn = null;
        DeletedBy = null;
        EnrollmentStatus = EnrollmentStatus.Pending;
        Role = CourseRole.Student;
        RespondedAt = null;
        RespondedById = null;
        RejectionReason = null;
        ResetBoundDevice();
        
        if (newStudentId is not null)
        {
            StudentIdInCourse = newStudentId;
        }
    }

    #endregion
}
