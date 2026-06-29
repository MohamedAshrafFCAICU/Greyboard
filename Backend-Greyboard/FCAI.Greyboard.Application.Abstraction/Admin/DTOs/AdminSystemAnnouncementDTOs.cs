using Greyboard.Domain.Entities.Admin.Enums;

namespace Greyboard.Application.Abstractions.Admin.DTOs;

// ─── System Announcements ───────────────────────────────────────

public class SystemAnnouncementResponse
{
    public Guid Id { get; set; }
    public string Title { get; set; } = string.Empty;
    public string Content { get; set; } = string.Empty;
    public string Priority { get; set; } = string.Empty;
    public string Status { get; set; } = string.Empty;
    public string? TargetRole { get; set; }
    public string CreatedByUserName { get; set; } = string.Empty;
    public DateTime? PublishedAt { get; set; }
    public DateTime? ExpiresAt { get; set; }
    public DateTime CreatedOn { get; set; }
}

public class CreateSystemAnnouncementRequest
{
    public string Title { get; set; } = string.Empty;
    public string Content { get; set; } = string.Empty;
    public SystemAnnouncementPriority Priority { get; set; } = SystemAnnouncementPriority.Normal;
    public string? TargetRole { get; set; }
    public DateTime? ExpiresAt { get; set; }
}

public class UpdateSystemAnnouncementRequest
{
    public string Title { get; set; } = string.Empty;
    public string Content { get; set; } = string.Empty;
    public SystemAnnouncementPriority Priority { get; set; } = SystemAnnouncementPriority.Normal;
    public string? TargetRole { get; set; }
    public DateTime? ExpiresAt { get; set; }
}

// ─── Active Announcements (for normal users) ────────────────────

public class ActiveSystemAnnouncementResponse
{
    public Guid Id { get; set; }
    public string Title { get; set; } = string.Empty;
    public string Content { get; set; } = string.Empty;
    public string Priority { get; set; } = string.Empty;
    public DateTime? PublishedAt { get; set; }
    public DateTime? ExpiresAt { get; set; }
}
