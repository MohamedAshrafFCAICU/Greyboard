namespace Greyboard.Application.Abstractions.Announcement.DTOs;

public class UpdateAnnouncementRequest
{
    public string Title { get; set; } = string.Empty;
    public string Content { get; set; } = string.Empty;
    public bool IsPinned { get; set; }
    public bool AllowComments { get; set; }
    public List<Guid>? RemoveAttachmentIds { get; set; }
}
