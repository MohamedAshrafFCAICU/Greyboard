namespace Greyboard.Application.Abstractions.Calendar.DTOs;

public class UpdateUserCalendarEventRequest
{
    public string Title { get; set; } = string.Empty;
    public string? Description { get; set; }
    public DateTime StartDateTime { get; set; }
    public DateTime EndDateTime { get; set; }
    public string? Color { get; set; }
    public bool UpdateAllInGroup { get; set; }
}
