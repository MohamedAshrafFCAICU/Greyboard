using Greyboard.Domain.Entities.Calendar.Enums;

namespace Greyboard.Application.Abstractions.Calendar.DTOs;

public class UpdateCourseCalendarEventRequest
{
    public string Title { get; set; } = string.Empty;
    public string? Description { get; set; }
    public DateTime StartDateTime { get; set; }
    public DateTime EndDateTime { get; set; }
    public CalendarEventType EventType { get; set; }
    public bool UpdateAllInGroup { get; set; }
}
