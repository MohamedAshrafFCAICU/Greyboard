namespace Greyboard.Application.Abstractions.CourseManagement.DTOs;

public class ReorderMaterialModulesRequest
{
    public List<Guid> ModuleIds { get; set; } = [];
}
