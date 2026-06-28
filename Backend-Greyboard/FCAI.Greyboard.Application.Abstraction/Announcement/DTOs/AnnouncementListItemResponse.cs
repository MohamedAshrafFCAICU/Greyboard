using Greyboard.Domain.Entities.Announcement;

namespace Greyboard.Application.Abstractions.Announcement.DTOs;

public class AnnouncementListItemResponse
{
    public Guid Id { get; set; }
    public Guid CreatedByUserId { get; set; }
    public string CreatedByName { get; set; } = string.Empty;
    public string Title { get; set; } = string.Empty;
    public string Content { get; set; } = string.Empty;
    public bool IsPinned { get; set; }
    public bool AllowComments { get; set; }
    public bool IsEdited { get; set; }
    public int CommentCount { get; set; }
    public int AttachmentCount { get; set; }
    public DateTime CreatedOn { get; set; }

    public static AnnouncementListItemResponse FromEntity(Greyboard.Domain.Entities.Announcement.Announcement announcement, string createdByName)
    {
        return new AnnouncementListItemResponse
        {
            Id = announcement.Id,
            CreatedByUserId = announcement.CreatedByUserId,
            CreatedByName = createdByName,
            Title = announcement.Title,
            Content = announcement.Content,
            IsPinned = announcement.IsPinned,
            AllowComments = announcement.AllowComments,
            IsEdited = announcement.IsEdited,
            CommentCount = announcement.Comments?.Count(c => !c.IsDeleted) ?? 0,
            AttachmentCount = announcement.Attachments?.Count(a => !a.IsDeleted) ?? 0,
            CreatedOn = announcement.CreatedOn
        };
    }
}
