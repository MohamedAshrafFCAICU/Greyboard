using Greyboard.Domain.SharedKernel.Base;

namespace Greyboard.Domain.Entities.CourseManagement;

public class CourseMaterial : Entity<Guid>
{
    protected CourseMaterial() { }

    public static CourseMaterial Create(
        Guid moduleId,
        string fileName,
        string filePath,
        string fileExtension,
        long fileSize,
        int orderIndex,
        string? externalUrlContent = null)
    {
        return new CourseMaterial
        {
            Id = Guid.NewGuid(),
            ModuleId = moduleId,
            FileName = fileName,
            FilePath = filePath,
            FileExtension = fileExtension,
            FileSize = fileSize,
            OrderIndex = orderIndex,
            ExternalUrlContent = externalUrlContent
        };
    }

    #region Relationship

    public Guid ModuleId { get; private set; }

    #endregion

    #region File Metadata

    public string FileName { get; private set; } = string.Empty;
    public string FilePath { get; private set; } = string.Empty;
    public string FileExtension { get; private set; } = string.Empty;
    public long FileSize { get; private set; }

    #endregion

    #region Content

    public string? ExternalUrlContent { get; private set; }
    public int OrderIndex { get; private set; }

    #endregion

    #region Domain Behavior

    public void SetOrderIndex(int orderIndex)
    {
        OrderIndex = orderIndex;
    }

    #endregion
}
