using Greyboard.Domain.SharedKernel.Base;

namespace Greyboard.Domain.Entities.Calendar;

public class UserCalendarEvent : Entity<Guid>, IAggregateRoot
{
    protected UserCalendarEvent() { }

    public static UserCalendarEvent Create(
        Guid userId,
        string title,
        DateTime startDateTime,
        DateTime endDateTime,
        string? description = null,
        string? color = null,
        bool isRecurring = false,
        Guid? recurrenceGroupId = null,
        DateTime? recurrenceEndDate = null)
    {
        return new UserCalendarEvent
        {
            Id = Guid.NewGuid(),
            UserId = userId,
            Title = title,
            Description = description,
            StartDateTime = startDateTime,
            EndDateTime = endDateTime,
            Color = color,
            IsRecurring = isRecurring,
            RecurrenceGroupId = recurrenceGroupId,
            RecurrenceEndDate = recurrenceEndDate
        };
    }

    #region Relationships

    public Guid UserId { get; private set; }

    #endregion

    #region Event Info

    public string Title { get; private set; } = string.Empty;
    public string? Description { get; private set; }
    public DateTime StartDateTime { get; private set; }
    public DateTime EndDateTime { get; private set; }
    public string? Color { get; private set; }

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
        string? color)
    {
        Title = title;
        Description = description;
        StartDateTime = startDateTime;
        EndDateTime = endDateTime;
        Color = color;
    }

    #endregion
}
