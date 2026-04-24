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

    public string FileName { get; set; } = string.Empty;
    public string FilePath { get; set; } = string.Empty;
    public string FileExtension { get; set; } = string.Empty;
    public long FileSize { get; set; }

    #endregion

    #region Content

    public string? ExternalUrlContent { get; set; }
    public int OrderIndex { get; set; }

    #endregion
}
