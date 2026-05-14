namespace Greyboard.Application.Abstractions.CourseManagement.DTOs;

public class CreateOrUpdateMaterialModuleRequest
{
    public string Name { get; set; } = string.Empty;
    public string? Description { get; set; }
}
