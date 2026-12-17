using FCAI.Greyboard.Domain.Repositories;
using Greyboard.Application.Abstractions.CourseManagement.Enums;
using Greyboard.Domain.Entities.CourseManagement.Enums;

namespace Greyboard.Application.Abstractions.CourseManagement.DTOs;

public class CourseListItemResponse
{
    public Guid CourseId { get; set; }
    public string CourseName { get; set; } = string.Empty;
    public string? CourseCode { get; set; }
    public string? Description { get; set; }
    public string? CoverImageUrl { get; set; }
    public int NumberOfStudentsEnrolled { get; set; }
    public string CreatorName { get; set; } = string.Empty;
    public string? UserRole { get; set; }
    public DateTime? EnrollmentDate { get; set; }
    public StudentIdGenerationType IdGenType { get; set; }
    public bool AllowDownloads { get; set; }
    public bool RestrictToSingleDevice { get; set; }

    public static CourseListItemResponse FromProjection(CourseListProjection projection, CourseUserRole? userRole)
    {
        return new CourseListItemResponse
        {
            CourseId = projection.CourseId,
            CourseName = projection.CourseName,
            CourseCode = projection.CourseCode,
            Description = projection.Description,
            CoverImageUrl = projection.CoverImageUrl,
            NumberOfStudentsEnrolled = projection.NumberOfStudentsEnrolled,
            CreatorName = projection.CreatorName,
            UserRole = userRole?.ToString(),
            EnrollmentDate = projection.EnrollmentDate,
            IdGenType = projection.IdGenType,
            AllowDownloads = projection.AllowDownloads,
            RestrictToSingleDevice = projection.RestrictToSingleDevice
        };
    }
}
