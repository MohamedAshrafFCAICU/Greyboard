namespace Greyboard.Application.Abstractions.CourseManagement.DTOs;

public class ReorderCourseMaterialsRequest
{
    public List<Guid> MaterialIds { get; set; } = [];
}
