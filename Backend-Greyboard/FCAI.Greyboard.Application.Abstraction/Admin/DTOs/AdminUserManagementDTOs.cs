namespace Greyboard.Application.Abstractions.Admin.DTOs;

// ─── User Management ────────────────────────────────────────────

public class AdminUserListItemResponse
{
    public Guid Id { get; set; }
    public string FirstName { get; set; } = string.Empty;
    public string LastName { get; set; } = string.Empty;
    public string Email { get; set; } = string.Empty;
    public string? Title { get; set; }
    public string? Country { get; set; }
    public string? PictureUrl { get; set; }
    public bool EmailConfirmed { get; set; }
    public bool IsLockedOut { get; set; }
    public List<string> Roles { get; set; } = [];
    public DateTime CreatedOn { get; set; }
    public DateTime? LastLoginAt { get; set; }
    public int ActiveSessionsCount { get; set; }
    public int CoursesCreatedCount { get; set; }
    public int CoursesEnrolledCount { get; set; }
}

public class AdminUserDetailResponse : AdminUserListItemResponse
{
    public DateOnly? DateOfBirth { get; set; }
    public DateTime? LastModifiedOn { get; set; }
    public int? FailedAccessCount { get; set; }
    public DateTime? LockoutEnd { get; set; }
    public List<AdminUserSessionResponse> ActiveSessions { get; set; } = [];
}

public class AdminUserSessionResponse
{
    public Guid SessionId { get; set; }
    public string? DeviceOs { get; set; }
    public string? DeviceType { get; set; }
    public string? BrowserName { get; set; }
    public string? BrowserVersion { get; set; }
    public string? IpAddress { get; set; }
    public string? LocationCountry { get; set; }
    public string? LocationCity { get; set; }
    public DateTime CreatedOn { get; set; }
    public DateTime ExpiresAt { get; set; }
    public string Status { get; set; } = string.Empty;
}

public class AdminCreateUserRequest
{
    public string FirstName { get; set; } = string.Empty;
    public string LastName { get; set; } = string.Empty;
    public string Email { get; set; } = string.Empty;
    public string Password { get; set; } = string.Empty;
    public string? Title { get; set; }
    public string Role { get; set; } = "User";
}

public class AdminUpdateUserRequest
{
    public string FirstName { get; set; } = string.Empty;
    public string LastName { get; set; } = string.Empty;
    public string? Title { get; set; }
    public string? Country { get; set; }
}

public class AdminChangeUserRoleRequest
{
    public string Role { get; set; } = string.Empty;
}

public class AdminUserListRequest
{
    public string? Search { get; set; }
    public string? Role { get; set; }
    public bool? EmailVerified { get; set; }
    public bool? IsLockedOut { get; set; }
    public string? SortBy { get; set; }
    public bool SortDescending { get; set; } = true;
    public int PageIndex { get; set; } = 1;
    public int PageSize { get; set; } = 20;
}
