using Greyboard.Domain.Entities.Classwork;

namespace Greyboard.Application.Abstractions.Classwork.DTOs;

public class SubmissionAttachmentResponse
{
    public Guid Id { get; set; }
    public string FileName { get; set; } = string.Empty;
    public string FileExtension { get; set; } = string.Empty;
    public long FileSize { get; set; }
    public DateTime CreatedOn { get; set; }

    public static SubmissionAttachmentResponse FromEntity(AssignmentSubmissionAttachment attachment)
    {
        return new SubmissionAttachmentResponse
        {
            Id = attachment.Id,
            FileName = attachment.File.FileName,
            FileExtension = attachment.File.FileExtension,
            FileSize = attachment.File.FileSize,
            CreatedOn = attachment.CreatedOn
        };
    }
}
