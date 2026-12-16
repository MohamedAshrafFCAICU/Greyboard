using Greyboard.Domain.Entities.CourseManagement;

namespace Greyboard.Application.Abstractions.CourseManagement.DTOs;

public class CourseMaterialResponse
{
    public Guid Id { get; set; }
    public Guid ModuleId { get; set; }
    public string FileName { get; set; } = string.Empty;
    public string FilePath { get; set; } = string.Empty;
    public string FileExtension { get; set; } = string.Empty;
    public long FileSize { get; set; }
    public int OrderIndex { get; set; }
    public bool IsDownloadable { get; set; }
    public bool IsScreenProtected { get; set; }
    public DateTime CreatedOn { get; set; }

    public static CourseMaterialResponse FromEntity(CourseMaterial material)
    {
        return new CourseMaterialResponse
        {
            Id = material.Id,
            ModuleId = material.ModuleId,
            FileName = material.FileName,
            FilePath = material.FilePath,
            FileExtension = material.FileExtension,
            FileSize = material.FileSize,
            OrderIndex = material.OrderIndex,
            IsDownloadable = material.IsDownloadable,
            IsScreenProtected = material.IsScreenProtected,
            CreatedOn = material.CreatedOn
        };
    }
}

public class UpdateCourseMaterialRestrictionsRequest
{
    public bool IsDownloadable { get; set; }
    public bool IsScreenProtected { get; set; }
}
