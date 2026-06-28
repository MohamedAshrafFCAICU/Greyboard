using Greyboard.Domain.Entities.Calendar.Enums;
using Greyboard.Domain.SharedKernel.Base;

namespace Greyboard.Domain.Entities.Calendar;

public class CalendarEvent : Entity<Guid>, IAggregateRoot
{
    protected CalendarEvent() { }

    public static CalendarEvent Create(
        Guid courseId,
        Guid createdByUserId,
        string title,
        DateTime startDateTime,
        DateTime endDateTime,
        CalendarEventType eventType,
        string? description = null,
        bool isRecurring = false,
        Guid? recurrenceGroupId = null,
        DateTime? recurrenceEndDate = null)
    {
        return new CalendarEvent
        {
            Id = Guid.NewGuid(),
            CourseId = courseId,
            CreatedByUserId = createdByUserId,
            Title = title,
            Description = description,
            StartDateTime = startDateTime,
            EndDateTime = endDateTime,
            EventType = eventType,
            Source = CalendarEventSource.Manual,
            IsRecurring = isRecurring,
            RecurrenceGroupId = recurrenceGroupId,
            RecurrenceEndDate = recurrenceEndDate
        };
    }

    public static CalendarEvent CreateFromQuiz(
        Guid courseId,
        Guid createdByUserId,
        Guid quizId,
        string title,
        DateTime startDateTime,
        int durationMinutes)
    {
        return new CalendarEvent
        {
            Id = Guid.NewGuid(),
            CourseId = courseId,
            CreatedByUserId = createdByUserId,
            Title = title,
            StartDateTime = startDateTime,
            EndDateTime = startDateTime.AddMinutes(durationMinutes),
            EventType = CalendarEventType.Quiz,
            Source = CalendarEventSource.AutoQuiz,
            LinkedEntityId = quizId,
            IsRecurring = false
        };
    }

    public static CalendarEvent CreateFromAssignment(
        Guid courseId,
        Guid createdByUserId,
        Guid assignmentId,
        string title,
        DateTime dueDate)
    {
        return new CalendarEvent
        {
            Id = Guid.NewGuid(),
            CourseId = courseId,
            CreatedByUserId = createdByUserId,
            Title = title,
            StartDateTime = dueDate,
            EndDateTime = dueDate,
            EventType = CalendarEventType.Assignment,
            Source = CalendarEventSource.AutoAssignment,
            LinkedEntityId = assignmentId,
            IsRecurring = false
        };
    }

    #region Relationships

    public Guid CourseId { get; private set; }
    public Guid CreatedByUserId { get; private set; }

    #endregion

    #region Event Info

    public string Title { get; private set; } = string.Empty;
    public string? Description { get; private set; }
    public DateTime StartDateTime { get; private set; }
    public DateTime EndDateTime { get; private set; }

    #endregion

    #region Classification

    public CalendarEventType EventType { get; private set; }
    public CalendarEventSource Source { get; private set; } = CalendarEventSource.Manual;
    public Guid? LinkedEntityId { get; private set; }

    #endregion

    #region Recurrence

    public bool IsRecurring { get; private set; }
    public Guid? RecurrenceGroupId { get; private set; }
    public DateTime? RecurrenceEndDate { get; private set; }

    #endregion

    #region Domain Behavior

    public void UpdateDetails(
        string title,
        string? description,
        DateTime startDateTime,
        DateTime endDateTime,
        CalendarEventType eventType)
    {
        Title = title;
        Description = description;
        StartDateTime = startDateTime;
        EndDateTime = endDateTime;
        EventType = eventType;
    }

    public void UpdateLinkedDates(DateTime startDateTime, DateTime endDateTime, string title)
    {
        StartDateTime = startDateTime;
        EndDateTime = endDateTime;
        Title = title;
    }

    #endregion
}
