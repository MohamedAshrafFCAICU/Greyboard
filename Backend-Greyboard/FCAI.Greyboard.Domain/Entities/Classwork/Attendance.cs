using Greyboard.Domain.SharedKernel.Base;

namespace Greyboard.Domain.Entities.Classwork;

public class Attendance : Entity<Guid>, IAggregateRoot
{
    protected Attendance() { }

    public static Attendance Create(
        Guid courseId,
        string topicName,
        decimal points)
    {
        return new Attendance
        {
            Id = Guid.NewGuid(),
            CourseId = courseId,
            TopicName = topicName,
            Points = points,
            NumberOfAttendedStudents = 0
        };
    }

    #region Relationships

    public Guid CourseId { get; private set; }

    #endregion

    #region Attendance Info

    public string TopicName { get; private set; } = string.Empty;
    public decimal Points { get; private set; }
    public int NumberOfAttendedStudents { get; private set; }

    #endregion

    #region Navigation Properties

    public ICollection<QRCode> QRCodes { get; set; } = [];
    public GradeItem? GradeItem { get; set; }

    #endregion

    #region Domain Behavior

    public void IncrementAttendedCount() => NumberOfAttendedStudents++;

    public void DecrementAttendedCount()
    {
        if (NumberOfAttendedStudents > 0)
            NumberOfAttendedStudents--;
    }

    public void SetAttendedCount(int count)
    {
        if (count >= 0)
            NumberOfAttendedStudents = count;
    }

    public void UpdateDetails(string topicName, decimal points)
    {
        TopicName = topicName;
        Points = points;
    }

    #endregion
}
