namespace Greyboard.Application.Abstractions.Announcement.DTOs;

public class CreateCommentRequest
{
    public string Content { get; set; } = string.Empty;
    public Guid? ParentCommentId { get; set; }
}
