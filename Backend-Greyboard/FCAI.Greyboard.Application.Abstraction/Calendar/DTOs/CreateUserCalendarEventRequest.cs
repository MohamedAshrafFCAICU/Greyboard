namespace Greyboard.Application.Abstractions.Calendar.DTOs;

public class CreateUserCalendarEventRequest
{
    public string Title { get; set; } = string.Empty;
    public string? Description { get; set; }
    public DateTime StartDateTime { get; set; }
    public DateTime EndDateTime { get; set; }
    public string? Color { get; set; }
    public bool IsRecurring { get; set; }
    public DateTime? RecurrenceEndDate { get; set; }
}
