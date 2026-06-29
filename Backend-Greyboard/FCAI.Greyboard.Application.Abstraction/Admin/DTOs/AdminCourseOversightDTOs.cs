namespace Greyboard.Application.Abstractions.Admin.DTOs;

// ─── Course Oversight ───────────────────────────────────────────

public class AdminCourseListItemResponse
{
    public Guid Id { get; set; }
    public string CourseName { get; set; } = string.Empty;
    public string? CourseCode { get; set; }
    public string GeneratedCode { get; set; } = string.Empty;
    public string CreatorName { get; set; } = string.Empty;
    public Guid CreatorId { get; set; }
    public string Status { get; set; } = string.Empty;
    public string Visibility { get; set; } = string.Empty;
    public int EnrollmentCount { get; set; }
    public int? MaxStudents { get; set; }
    public int PendingEnrollments { get; set; }
    public int AssignmentCount { get; set; }
    public int QuizCount { get; set; }
    public DateTime CreatedOn { get; set; }
}

public class AdminCourseDetailResponse : AdminCourseListItemResponse
{
    public string? Description { get; set; }
    public string? CoverImageUrl { get; set; }
    public bool AllowWaitlist { get; set; }
    public string? SpecifiedDomain { get; set; }
    public string? CoursePolicy { get; set; }
    public string? GradingPolicy { get; set; }
    public int AcceptedEnrollments { get; set; }
    public int RejectedEnrollments { get; set; }
    public int LeftEnrollments { get; set; }
    public int MaterialModuleCount { get; set; }
    public int AnnouncementCount { get; set; }
}

public class AdminCourseListRequest
{
    public string? Search { get; set; }
    public string? Status { get; set; }
    public string? Visibility { get; set; }
    public Guid? CreatorId { get; set; }
    public string? SortBy { get; set; }
    public bool SortDescending { get; set; } = true;
    public int PageIndex { get; set; } = 1;
    public int PageSize { get; set; } = 20;
}

public class AdminTransferCourseRequest
{
    public Guid NewOwnerId { get; set; }
}
