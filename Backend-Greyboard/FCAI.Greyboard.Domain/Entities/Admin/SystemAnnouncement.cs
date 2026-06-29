using Greyboard.Domain.Entities.Admin.Enums;
using Greyboard.Domain.SharedKernel.Base;

namespace Greyboard.Domain.Entities.Admin;

/// <summary>
/// Platform-wide announcements created by admins (e.g., maintenance notices, policy changes).
/// Independent from the user notification pipeline — stored in its own table.
/// </summary>
public class SystemAnnouncement : Entity<Guid>, IAggregateRoot
{
    protected SystemAnnouncement() { }

    public static SystemAnnouncement Create(
        Guid createdByUserId,
        string title,
        string content,
        SystemAnnouncementPriority priority = SystemAnnouncementPriority.Normal,
        string? targetRole = null,
        DateTime? expiresAt = null)
    {
        return new SystemAnnouncement
        {
            Id = Guid.NewGuid(),
            CreatedByUserId = createdByUserId,
            Title = title,
            Content = content,
            Priority = priority,
            Status = SystemAnnouncementStatus.Published,
            TargetRole = targetRole,
            ExpiresAt = expiresAt,
            PublishedAt = DateTime.UtcNow
        };
    }

    #region Relationship

    public Guid CreatedByUserId { get; private set; }

    #endregion

    #region Content

    public string Title { get; private set; } = string.Empty;
    public string Content { get; private set; } = string.Empty;

    #endregion

    #region Settings

    public SystemAnnouncementPriority Priority { get; private set; } = SystemAnnouncementPriority.Normal;
    public SystemAnnouncementStatus Status { get; private set; } = SystemAnnouncementStatus.Draft;

    /// <summary>
    /// If set, only users with this role see the announcement (e.g., "Instructor", "Student").
    /// Null means visible to all users.
    /// </summary>
    public string? TargetRole { get; private set; }

    #endregion

    #region Dates

    public DateTime? PublishedAt { get; private set; }
    public DateTime? ExpiresAt { get; private set; }

    #endregion

    #region Domain Behavior

    public bool IsExpired => ExpiresAt.HasValue && DateTime.UtcNow > ExpiresAt.Value;
    public bool IsActive => Status == SystemAnnouncementStatus.Published && !IsExpired;

    public void Update(string title, string content, SystemAnnouncementPriority priority, string? targetRole, DateTime? expiresAt)
    {
        Title = title;
        Content = content;
        Priority = priority;
        TargetRole = targetRole;
        ExpiresAt = expiresAt;
    }

    public void Publish()
    {
        Status = SystemAnnouncementStatus.Published;
        PublishedAt = DateTime.UtcNow;
    }

    public void Archive()
    {
        Status = SystemAnnouncementStatus.Archived;
    }

    public void Expire()
    {
        Status = SystemAnnouncementStatus.Expired;
    }

    #endregion
}
