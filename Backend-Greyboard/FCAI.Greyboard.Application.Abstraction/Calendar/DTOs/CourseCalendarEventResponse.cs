namespace Greyboard.Application.Abstractions.Calendar.DTOs;

public class CourseCalendarEventResponse
{
    public Guid Id { get; set; }
    public string Title { get; set; } = string.Empty;
    public string? Description { get; set; }
    public DateTime StartDateTime { get; set; }
    public DateTime EndDateTime { get; set; }
    public string EventType { get; set; } = string.Empty;
    public string Source { get; set; } = string.Empty;
    public Guid? LinkedEntityId { get; set; }
    public string Color { get; set; } = string.Empty;
    public bool IsRecurring { get; set; }
    public Guid? RecurrenceGroupId { get; set; }
    public string CreatedByUserName { get; set; } = string.Empty;
    public DateTime CreatedOn { get; set; }
}
