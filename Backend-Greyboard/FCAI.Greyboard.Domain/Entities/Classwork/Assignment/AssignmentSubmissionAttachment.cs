using Greyboard.Domain.Entities.Classwork.ValueObjects;
using Greyboard.Domain.SharedKernel.Base;

namespace FCAI.Greyboard.Domain.Entities.Classwork.Assignment;

public class AssignmentSubmissionAttachment : Entity<Guid>
{
    protected AssignmentSubmissionAttachment() { }

    public static AssignmentSubmissionAttachment Create(
        Guid assignmentSubmissionId,
        string fileName,
        string fileExtension,
        long fileSize,
        string filePath)
    {
        return new AssignmentSubmissionAttachment
        {
            Id = Guid.NewGuid(),
            AssignmentSubmissionId = assignmentSubmissionId,
            File = new FileMetadata(fileName, fileExtension, fileSize, filePath)
        };
    }

    #region Relationship

    public Guid AssignmentSubmissionId { get; private set; }

    #endregion

    #region File Data

    public FileMetadata File { get; private set; } = null!;

    #endregion
}
