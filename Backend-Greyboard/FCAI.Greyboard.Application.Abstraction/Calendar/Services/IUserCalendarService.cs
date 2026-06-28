using Greyboard.Application.Abstractions.Calendar.DTOs;

namespace Greyboard.Application.Abstractions.Calendar.Services;

public interface IUserCalendarService
{
    Task<List<UserCalendarEventResponse>> CreateEventAsync(
        Guid userId, CreateUserCalendarEventRequest request,
        CancellationToken cancellationToken = default);

    Task<UserCalendarEventResponse> UpdateEventAsync(
        Guid eventId, Guid userId, UpdateUserCalendarEventRequest request,
        CancellationToken cancellationToken = default);

    Task DeleteEventAsync(
        Guid eventId, Guid userId, bool deleteAll = false,
        CancellationToken cancellationToken = default);

    Task<List<AggregatedCalendarEventResponse>> GetAggregatedEventsAsync(
        Guid userId, int? year = null, int? month = null,
        CancellationToken cancellationToken = default);
}
