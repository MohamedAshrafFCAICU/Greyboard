using Greyboard.Domain.Entities.CourseManagement;

namespace Greyboard.Application.Abstractions.CourseManagement.DTOs;

public class MaterialModuleResponse
{
    public Guid ModuleId { get; set; }
    public Guid CourseId { get; set; }
    public string Name { get; set; } = string.Empty;
    public string? Description { get; set; }
    public int OrderIndex { get; set; }
    public DateTime CreatedOn { get; set; }

    public static MaterialModuleResponse FromEntity(MaterialModule module)
    {
        return new MaterialModuleResponse
        {
            ModuleId = module.Id,
            CourseId = module.CourseId,
            Name = module.Name,
            Description = module.Description,
            OrderIndex = module.OrderIndex,
            CreatedOn = module.CreatedOn
        };
    }
}
