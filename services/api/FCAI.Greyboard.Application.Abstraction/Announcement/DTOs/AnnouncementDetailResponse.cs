using Greyboard.Domain.Entities.Announcement;

namespace Greyboard.Application.Abstractions.Announcement.DTOs;

public class AnnouncementDetailResponse
{
    public Guid Id { get; set; }
    public Guid CourseId { get; set; }
    public Guid CreatedByUserId { get; set; }
    public string CreatedByName { get; set; } = string.Empty;
    public string Title { get; set; } = string.Empty;
    public string Content { get; set; } = string.Empty;
    public bool IsPinned { get; set; }
    public bool AllowComments { get; set; }
    public bool IsEdited { get; set; }
    public DateTime CreatedOn { get; set; }
    public List<AnnouncementAttachmentResponse> Attachments { get; set; } = [];
    public int CommentCount { get; set; }

    public static AnnouncementDetailResponse FromEntity(Greyboard.Domain.Entities.Announcement.Announcement announcement, string createdByName)
    {
        return new AnnouncementDetailResponse
        {
            Id = announcement.Id,
            CourseId = announcement.CourseId,
            CreatedByUserId = announcement.CreatedByUserId,
            CreatedByName = createdByName,
            Title = announcement.Title,
            Content = announcement.Content,
            IsPinned = announcement.IsPinned,
            AllowComments = announcement.AllowComments,
            IsEdited = announcement.IsEdited,
            CreatedOn = announcement.CreatedOn,
            Attachments = announcement.Attachments?
                .Where(a => !a.IsDeleted)
                .Select(AnnouncementAttachmentResponse.FromEntity)
                .ToList() ?? [],
            CommentCount = announcement.Comments?.Count(c => !c.IsDeleted) ?? 0
        };
    }
}
