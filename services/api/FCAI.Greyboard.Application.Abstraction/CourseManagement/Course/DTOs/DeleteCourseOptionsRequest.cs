namespace Greyboard.Application.Abstractions.CourseManagement.DTOs;

public record DeleteCourseOptionsRequest
{
    public bool DeleteCourse { get; init; } = true;
    public bool DeleteAnnouncements { get; init; }
    public bool DeleteClasswork { get; init; }
    public bool DeleteContent { get; init; }
    public bool DeletePeople { get; init; }
    public bool DeleteCalendar { get; init; }
    public bool DeleteGrades { get; init; }
    public bool DeleteAttendance { get; init; }

    public bool HasAnyDataSelection =>
        DeleteAnnouncements ||
        DeleteClasswork ||
        DeleteContent ||
        DeletePeople ||
        DeleteCalendar ||
        DeleteGrades ||
        DeleteAttendance;
}
