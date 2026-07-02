using FCAI.Greyboard.Domain.Entities.Classwork.Assignment;

namespace Greyboard.Application.Abstractions.Classwork.DTOs;

public class AssignmentAttachmentResponse
{
    public Guid Id { get; set; }
    public string FileName { get; set; } = string.Empty;
    public string FileExtension { get; set; } = string.Empty;
    public long FileSize { get; set; }
    public DateTime CreatedOn { get; set; }

    public static AssignmentAttachmentResponse FromEntity(AssignmentAttachment attachment)
    {
        return new AssignmentAttachmentResponse
        {
            Id = attachment.Id,
            FileName = attachment.File.FileName,
            FileExtension = attachment.File.FileExtension,
            FileSize = attachment.File.FileSize,
            CreatedOn = attachment.CreatedOn
        };
    }
}
