using Greyboard.Domain.SharedKernel.Base;

namespace Greyboard.Domain.Entities.CourseManagement;

public class MaterialModule : Entity<Guid>
{
    protected MaterialModule() { }

    public static MaterialModule Create(
        Guid courseId,
        string name,
        int orderIndex,
        string? description = null)
    {
        return new MaterialModule
        {
            Id = Guid.NewGuid(),
            CourseId = courseId,
            Name = name,
            OrderIndex = orderIndex,
            Description = description
        };
    }

    #region Relationship

    public Guid CourseId { get; private set; }

    #endregion

    #region Properties

    public string Name { get; private set; } = string.Empty;
    public string? Description { get; private set; }
    public int OrderIndex { get; private set; }

    #endregion

    #region Navigation Properties

    public ICollection<CourseMaterial> Materials { get; set; } = [];

    #endregion

    #region Domain Behavior

    public void Update(string name, string? description)
    {
        Name = name;
        Description = description;
    }

    public void SetOrderIndex(int orderIndex)
    {
        OrderIndex = orderIndex;
    }

    #endregion
}
