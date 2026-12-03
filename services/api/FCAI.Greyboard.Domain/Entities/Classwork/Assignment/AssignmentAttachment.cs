using Greyboard.Domain.Entities.Classwork.ValueObjects;
using Greyboard.Domain.SharedKernel.Base;

namespace FCAI.Greyboard.Domain.Entities.Classwork.Assignment;

public class AssignmentAttachment : Entity<Guid>
{
    protected AssignmentAttachment() { }

    public static AssignmentAttachment Create(
        Guid assignmentId,
        string fileName,
        string fileExtension,
        long fileSize,
        string filePath)
    {
        return new AssignmentAttachment
        {
            Id = Guid.NewGuid(),
            AssignmentId = assignmentId,
            File = new FileMetadata(fileName, fileExtension, fileSize, filePath)
        };
    }

    #region Relationship

    public Guid AssignmentId { get; private set; }

    #endregion

    #region File Data

    public FileMetadata File { get; private set; } = null!;

    #endregion
}
