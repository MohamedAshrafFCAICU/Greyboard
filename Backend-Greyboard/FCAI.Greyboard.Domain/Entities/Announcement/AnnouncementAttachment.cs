using Greyboard.Domain.Entities.Classwork.ValueObjects;
using Greyboard.Domain.SharedKernel.Base;

namespace Greyboard.Domain.Entities.Announcement;

public class AnnouncementAttachment : Entity<Guid>
{
    protected AnnouncementAttachment() { }

    public static AnnouncementAttachment Create(
        Guid announcementId,
        string fileName,
        string fileExtension,
        long fileSize,
        string filePath)
    {
        return new AnnouncementAttachment
        {
            Id = Guid.NewGuid(),
            AnnouncementId = announcementId,
            File = new FileMetadata(fileName, fileExtension, fileSize, filePath)
        };
    }

    #region Relationship

    public Guid AnnouncementId { get; private set; }

    #endregion

    #region File Data

    public FileMetadata File { get; private set; } = null!;

    #endregion
}
