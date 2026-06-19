using Greyboard.Domain.Entities.Classwork.Enums;
using Greyboard.Domain.SharedKernel.Base;

namespace Greyboard.Domain.Entities.Classwork;

public class GradeItem : Entity<Guid>, IAggregateRoot
{
    protected GradeItem() { }

    public static GradeItem Create(
        Guid courseId,
        string name,
        decimal totalPoints,
        GradeItemType type,
        bool isPublished = false,
        Guid? assignmentId = null,
        Guid? quizId = null,
        Guid? attendanceId = null)
    {
        return new GradeItem
        {
            Id = Guid.NewGuid(),
            CourseId = courseId,
            Name = name,
            TotalPoints = totalPoints,
            Type = type,
            IsPublished = isPublished,
            AssignmentId = assignmentId,
            QuizId = quizId,
            AttendanceId = attendanceId
        };
    }

    #region Relationships

    public Guid CourseId { get; private set; }
    public Guid? AssignmentId { get; private set; }
    public Guid? QuizId { get; private set; }
    public Guid? AttendanceId { get; private set; }

    #endregion

    #region GradeItem Info

    public string Name { get; private set; } = string.Empty;
    public decimal TotalPoints { get; private set; }
    public GradeItemType Type { get; private set; }
    public bool IsPublished { get; private set; }

    #endregion

    #region Navigation Properties

    public ICollection<Grade> Grades { get; set; } = [];

    #endregion

    #region Domain Behavior

    public void UpdateDetails(string name, decimal totalPoints)
    {
        Name = name;
        TotalPoints = totalPoints;
    }

    public void SetPublishedStatus(bool isPublished)
    {
        IsPublished = isPublished;
    }

    #endregion
}
