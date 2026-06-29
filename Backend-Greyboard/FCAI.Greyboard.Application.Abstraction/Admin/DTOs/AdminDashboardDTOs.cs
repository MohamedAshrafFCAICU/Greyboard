namespace Greyboard.Application.Abstractions.Admin.DTOs;

// ─── Dashboard ──────────────────────────────────────────────────

public class AdminDashboardResponse
{
    // Core Metrics
    public int TotalUsers { get; set; }
    public int ActiveSessionsCount { get; set; }
    public int TotalCourses { get; set; }
    public int ActiveCourses { get; set; }
    public int ArchivedCourses { get; set; }
    public int TotalEnrollments { get; set; }
    public int PendingEnrollments { get; set; }
    public int TotalAssignments { get; set; }
    public int TotalQuizzes { get; set; }
    public int UnverifiedEmailUsers { get; set; }
    public int NewUsersThisMonth { get; set; }
    public int NewUsersThisWeek { get; set; }

    // Storage
    public StorageUsageResponse StorageUsage { get; set; } = new();

    // Trends
    public List<TrendDataPoint> UserRegistrationTrend { get; set; } = [];
    public List<TrendDataPoint> CourseCreationTrend { get; set; } = [];

    // Top Courses
    public List<TopCourseResponse> TopCoursesByEnrollment { get; set; } = [];

    // Flagged Content
    public int PlagiarismReportsCount { get; set; }
    public int CheatingReportsCount { get; set; }
}

public class StorageUsageResponse
{
    public long TotalBytes { get; set; }
    public long ProfilePicturesBytes { get; set; }
    public long CourseMaterialsBytes { get; set; }
    public long AssignmentsBytes { get; set; }
    public long SubmissionsBytes { get; set; }
    public long AttachmentsBytes { get; set; }
    public long TempBytes { get; set; }
    public string TotalFormatted { get; set; } = string.Empty;
}

public class TrendDataPoint
{
    public DateTime Date { get; set; }
    public int Count { get; set; }
}

public class TopCourseResponse
{
    public Guid CourseId { get; set; }
    public string CourseName { get; set; } = string.Empty;
    public string? CourseCode { get; set; }
    public string CreatorName { get; set; } = string.Empty;
    public int EnrollmentCount { get; set; }
}
