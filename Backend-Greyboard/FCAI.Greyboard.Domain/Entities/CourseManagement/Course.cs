using Greyboard.Domain.Entities.CourseManagement.Enums;
using Greyboard.Domain.SharedKernel.Base;

namespace Greyboard.Domain.Entities.CourseManagement;

public class Course : Entity<Guid>, IAggregateRoot
{
    protected Course() { }

    public static Course Create(
        Guid creatorId,
        string courseName,
        string generatedCode,
        StudentIdGenerationType idGenType,
        string? courseCode = null,
        string? description = null,
        int? maxStudents = null,
        bool allowWaitlist = false,
        string? specifiedDomain = null)
    {
        return new Course
        {
            Id = Guid.NewGuid(),
            CreatorId = creatorId,
            CourseName = courseName,
            GeneratedCode = generatedCode,
            IdGenType = idGenType,
            CourseCode = courseCode,
            Description = description,
            Status = CourseStatus.Active,
            Visibility = CourseVisibility.Private,
            NumberOfStudentsEnrolled = 0,
            MaxStudents = maxStudents,
            AllowWaitlist = allowWaitlist,
            SpecifiedDomain = specifiedDomain
        };
    }

    #region Relationship

    public Guid CreatorId { get; private set; }

    #endregion

    #region Course Info

    public string CourseName { get; set; } = string.Empty;
    public string? CourseCode { get; set; }
    public string? Description { get; set; }
    public string? CoverImageUrl { get; set; }
    public string GeneratedCode { get; private set; } = string.Empty;

    #endregion

    #region Settings

    public CourseStatus Status { get; private set; } = CourseStatus.Active;
    public CourseVisibility Visibility { get; set; } = CourseVisibility.Private;
    public int NumberOfStudentsEnrolled { get; private set; }
    public int? MaxStudents { get; set; }
    public bool AllowWaitlist { get; set; }
    public string? SpecifiedDomain { get; set; }
    public StudentIdGenerationType IdGenType { get; set; }

    #endregion

    #region Policies

    public string? CoursePolicy { get; set; }
    public string? GradingPolicy { get; set; }

    #endregion

    #region Navigation Properties

    public ICollection<CourseEnrollment> Enrollments { get; set; } = [];
    public ICollection<MaterialModule> Modules { get; set; } = [];

    #endregion

    #region Domain Behavior

    public bool IsFull => MaxStudents.HasValue && NumberOfStudentsEnrolled >= MaxStudents.Value;

    public void Archive()
    {
        Status = CourseStatus.Archived;
    }

    public void Activate()
    {
        Status = CourseStatus.Active;
    }

    public void IncrementEnrollmentCount() => NumberOfStudentsEnrolled++;

    public void DecrementEnrollmentCount()
    {
        if (NumberOfStudentsEnrolled > 0)
            NumberOfStudentsEnrolled--;
    }

    #endregion
}
