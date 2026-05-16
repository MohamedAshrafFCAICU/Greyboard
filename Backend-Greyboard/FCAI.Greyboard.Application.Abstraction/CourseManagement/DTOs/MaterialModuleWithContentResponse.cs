using Greyboard.Domain.Entities.CourseManagement;

namespace Greyboard.Application.Abstractions.CourseManagement.DTOs;

public class MaterialModuleWithContentResponse
{
    public Guid ModuleId { get; set; }
    public Guid CourseId { get; set; }
    public string Name { get; set; } = string.Empty;
    public string? Description { get; set; }
    public int OrderIndex { get; set; }
    public DateTime CreatedOn { get; set; }
    public List<CourseMaterialResponse> Materials { get; set; } = [];

    public static MaterialModuleWithContentResponse FromEntity(MaterialModule module)
    {
        return new MaterialModuleWithContentResponse
        {
            ModuleId = module.Id,
            CourseId = module.CourseId,
            Name = module.Name,
            Description = module.Description,
            OrderIndex = module.OrderIndex,
            CreatedOn = module.CreatedOn,
            Materials = module.Materials
                .Where(m => !m.IsDeleted)
                .OrderBy(m => m.OrderIndex)
                .Select(CourseMaterialResponse.FromEntity)
                .ToList()
        };
    }
}
