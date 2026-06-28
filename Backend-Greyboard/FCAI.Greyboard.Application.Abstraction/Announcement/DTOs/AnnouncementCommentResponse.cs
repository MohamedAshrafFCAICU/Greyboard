namespace Greyboard.Application.Abstractions.Announcement.DTOs;

public class AnnouncementCommentResponse
{
    public Guid Id { get; set; }
    public Guid AnnouncementId { get; set; }
    public Guid UserId { get; set; }
    public string CreatedByName { get; set; } = string.Empty;
    public Guid? ParentCommentId { get; set; }
    public string Content { get; set; } = string.Empty;
    public bool IsPinned { get; set; }
    public bool IsEdited { get; set; }
    public DateTime CreatedOn { get; set; }
    public List<AnnouncementCommentResponse> Replies { get; set; } = [];
}
