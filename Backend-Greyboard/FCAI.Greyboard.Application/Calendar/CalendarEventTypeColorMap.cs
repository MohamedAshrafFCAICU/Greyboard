using Greyboard.Domain.Entities.Calendar.Enums;

namespace Greyboard.Application.Calendar;

/// <summary>
/// Maps CalendarEventType to a default hex color for frontend rendering.
/// </summary>
public static class CalendarEventTypeColorMap
{
    private static readonly Dictionary<CalendarEventType, string> Colors = new()
    {
        { CalendarEventType.Lecture, "#4A90D9" },    // Blue
        { CalendarEventType.Lab, "#50C878" },         // Green
        { CalendarEventType.Exam, "#E74C3C" },        // Red
        { CalendarEventType.Meeting, "#9B59B6" },     // Purple
        { CalendarEventType.Assignment, "#F39C12" },  // Amber
        { CalendarEventType.Quiz, "#E67E22" },        // Orange
        { CalendarEventType.Other, "#95A5A6" }        // Gray
    };

    public const string DefaultPersonalEventColor = "#3498DB";

    public static string GetColor(CalendarEventType eventType)
    {
        return Colors.TryGetValue(eventType, out var color) ? color : Colors[CalendarEventType.Other];
    }
}
