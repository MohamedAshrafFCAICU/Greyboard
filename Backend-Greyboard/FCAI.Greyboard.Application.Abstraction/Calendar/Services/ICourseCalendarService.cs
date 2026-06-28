using Greyboard.Application.Abstractions.Calendar.DTOs;

namespace Greyboard.Application.Abstractions.Calendar.Services;

public interface ICourseCalendarService
{
    Task<List<CourseCalendarEventResponse>> CreateEventAsync(
        Guid courseId, Guid userId, CreateCourseCalendarEventRequest request,
        CancellationToken cancellationToken = default);

    Task<CourseCalendarEventResponse> UpdateEventAsync(
        Guid courseId, Guid eventId, Guid userId, UpdateCourseCalendarEventRequest request,
        CancellationToken cancellationToken = default);

    Task DeleteEventAsync(
        Guid courseId, Guid eventId, Guid userId, bool deleteAll = false,
        CancellationToken cancellationToken = default);

    Task<List<CourseCalendarEventResponse>> GetCourseEventsAsync(
        Guid courseId, Guid userId, int? year = null, int? month = null,
        CancellationToken cancellationToken = default);

    Task<CourseCalendarEventResponse> GetEventByIdAsync(
        Guid courseId, Guid eventId, Guid userId,
        CancellationToken cancellationToken = default);

    // Auto-sync methods called from Assignment/Quiz services
    Task SyncQuizEventAsync(
        Guid courseId, Guid userId, Guid quizId, string title,
        DateTime startDateTime, int durationMinutes,
        CancellationToken cancellationToken = default);

    Task SyncAssignmentEventAsync(
        Guid courseId, Guid userId, Guid assignmentId, string title, DateTime dueDate,
        CancellationToken cancellationToken = default);

    Task RemoveLinkedEventAsync(
        Guid courseId, Guid linkedEntityId,
        CancellationToken cancellationToken = default);
}
