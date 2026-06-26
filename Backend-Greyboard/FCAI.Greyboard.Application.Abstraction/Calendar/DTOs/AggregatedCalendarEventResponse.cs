namespace Greyboard.Application.Abstractions.Calendar.DTOs;

public class AggregatedCalendarEventResponse
{
    public Guid Id { get; set; }
    public string Title { get; set; } = string.Empty;
    public string? Description { get; set; }
    public DateTime StartDateTime { get; set; }
    public DateTime EndDateTime { get; set; }
    public string Color { get; set; } = string.Empty;

    /// <summary>
    /// "course" or "personal"
    /// </summary>
    public string EventSource { get; set; } = string.Empty;

    public Guid? CourseId { get; set; }
    public string? CourseName { get; set; }

    /// <summary>
    /// Only populated for course events (e.g., "Lecture", "Exam")
    /// </summary>
    public string? EventType { get; set; }

    public bool IsRecurring { get; set; }
    public Guid? RecurrenceGroupId { get; set; }
}
