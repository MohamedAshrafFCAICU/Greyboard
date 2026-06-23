namespace Greyboard.Application.Abstractions.Announcement.DTOs;

public class CreateAnnouncementRequest
{
    public string Title { get; set; } = string.Empty;
    public string Content { get; set; } = string.Empty;
    public bool IsPinned { get; set; }
    public bool AllowComments { get; set; } = true;
}
