using Greyboard.Domain.Entities.Announcement;

namespace Greyboard.Application.Abstractions.Announcement.DTOs;

public class AnnouncementAttachmentResponse
{
    public Guid Id { get; set; }
    public string FileName { get; set; } = string.Empty;
    public string FileExtension { get; set; } = string.Empty;
    public long FileSize { get; set; }
    public DateTime CreatedOn { get; set; }

    public static AnnouncementAttachmentResponse FromEntity(AnnouncementAttachment attachment)
    {
        return new AnnouncementAttachmentResponse
        {
            Id = attachment.Id,
            FileName = attachment.File.FileName,
            FileExtension = attachment.File.FileExtension,
            FileSize = attachment.File.FileSize,
            CreatedOn = attachment.CreatedOn
        };
    }
}
