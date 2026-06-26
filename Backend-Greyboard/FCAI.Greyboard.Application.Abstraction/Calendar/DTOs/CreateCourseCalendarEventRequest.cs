using Greyboard.Domain.Entities.Calendar.Enums;

namespace Greyboard.Application.Abstractions.Calendar.DTOs;

public class CreateCourseCalendarEventRequest
{
    public string Title { get; set; } = string.Empty;
    public string? Description { get; set; }
    public DateTime StartDateTime { get; set; }
    public DateTime EndDateTime { get; set; }
    public CalendarEventType EventType { get; set; }
    public bool IsRecurring { get; set; }
    public DateTime? RecurrenceEndDate { get; set; }
}
