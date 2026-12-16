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
        string? specifiedDomain = null,
        CourseVisibility visibility = CourseVisibility.Private,
        string? coverImageUrl = null,
        string? coursePolicy = null,
        string? gradingPolicy = null,
        bool allowDownloads = false,
        bool restrictToSingleDevice = false)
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
            Visibility = visibility,
            NumberOfStudentsEnrolled = 0,
            MaxStudents = maxStudents,
            AllowWaitlist = allowWaitlist,
            AllowDownloads = allowDownloads,
            RestrictToSingleDevice = restrictToSingleDevice,
            SpecifiedDomain = specifiedDomain,
            CoverImageUrl = coverImageUrl,
            CoursePolicy = coursePolicy,
            GradingPolicy = gradingPolicy
        };
    }

    #region Relationship

    public Guid CreatorId { get; private set; }

    #endregion

    #region Course Info

    public string CourseName { get; private set; } = string.Empty;
    public string? CourseCode { get; private set; }
    public string? Description { get; private set; }
    public string? CoverImageUrl { get; private set; }
    public string GeneratedCode { get; private set; } = string.Empty;

    #endregion

    #region Settings

    public CourseStatus Status { get; private set; } = CourseStatus.Active;
    public CourseVisibility Visibility { get; private set; } = CourseVisibility.Private;
    public int NumberOfStudentsEnrolled { get; private set; }
    public int? MaxStudents { get; private set; }
    public bool AllowWaitlist { get; private set; }
    public bool AllowDownloads { get; private set; }
    public bool RestrictToSingleDevice { get; private set; }
    public string? SpecifiedDomain { get; private set; }
    public StudentIdGenerationType IdGenType { get; private set; }

    #endregion

    #region Policies

    public string? CoursePolicy { get; private set; }
    public string? GradingPolicy { get; private set; }

    #endregion

    #region Navigation Properties

    public ICollection<CourseEnrollment> Enrollments { get; set; } = [];
    public ICollection<MaterialModule> Modules { get; set; } = [];

    #endregion

    #region Domain Behavior

    public bool IsFull => MaxStudents.HasValue && NumberOfStudentsEnrolled >= MaxStudents.Value;

    public void Update(
        string courseName,
        string? courseCode,
        string? description,
        string? coverImageUrl,
        CourseVisibility visibility,
        int? maxStudents,
        bool allowWaitlist,
        string? specifiedDomain,
        StudentIdGenerationType idGenType,
        string? coursePolicy,
        string? gradingPolicy,
        bool? allowDownloads = null,
        bool? restrictToSingleDevice = null)
    {
        CourseName = courseName;
        CourseCode = courseCode;
        Description = description;
        CoverImageUrl = coverImageUrl;
        Visibility = visibility;
        MaxStudents = maxStudents;
        AllowWaitlist = allowWaitlist;
        if (allowDownloads.HasValue)
            AllowDownloads = allowDownloads.Value;
        if (restrictToSingleDevice.HasValue)
            RestrictToSingleDevice = restrictToSingleDevice.Value;
        SpecifiedDomain = specifiedDomain;
        IdGenType = idGenType;
        CoursePolicy = coursePolicy;
        GradingPolicy = gradingPolicy;
    }

    public void Archive()
    {
        Status = CourseStatus.Archived;
    }

    public void Activate()
    {
        Status = CourseStatus.Active;
    }

    public void TransferOwnership(Guid newCreatorId)
    {
        CreatorId = newCreatorId;
    }

    public void IncrementEnrollmentCount() => NumberOfStudentsEnrolled++;

    public void DecrementEnrollmentCount()
    {
        if (NumberOfStudentsEnrolled > 0)
            NumberOfStudentsEnrolled--;
    }

    public void ResetEnrollmentCount()
    {
        NumberOfStudentsEnrolled = 0;
    }

    #endregion
}
