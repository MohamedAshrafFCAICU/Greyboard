using Greyboard.Application.Abstractions.Calendar.DTOs;
using Greyboard.Application.Abstractions.Calendar.Services;
using Greyboard.Application.SharedKernel.Exceptions;
using Greyboard.Domain.Entities.Calendar;
using Greyboard.Domain.Entities.CourseManagement;
using Greyboard.Domain.SharedKernel.Interfaces;
using Microsoft.Extensions.Logging;

namespace Greyboard.Application.Calendar.Services;

public class UserCalendarService : IUserCalendarService
{
    private readonly IUnitOfWork _unitOfWork;
    private readonly IUserEnrolledCourseRepository _userEnrolledCourseRepository;
    private readonly ILogger<UserCalendarService> _logger;

    public UserCalendarService(
        IUnitOfWork unitOfWork,
        IUserEnrolledCourseRepository userEnrolledCourseRepository,
        ILogger<UserCalendarService> logger)
    {
        _unitOfWork = unitOfWork;
        _userEnrolledCourseRepository = userEnrolledCourseRepository;
        _logger = logger;
    }

    public async Task<List<UserCalendarEventResponse>> CreateEventAsync(
        Guid userId, CreateUserCalendarEventRequest request,
        CancellationToken cancellationToken = default)
    {
        var events = new List<UserCalendarEvent>();

        if (request.IsRecurring && request.RecurrenceEndDate.HasValue)
        {
            var recurrenceGroupId = Guid.NewGuid();
            var currentStart = request.StartDateTime;
            var duration = request.EndDateTime - request.StartDateTime;

            while (currentStart <= request.RecurrenceEndDate.Value)
            {
                var userEvent = UserCalendarEvent.Create(
                    userId, request.Title,
                    currentStart, currentStart.Add(duration),
                    request.Description,
                    request.Color ?? CalendarEventTypeColorMap.DefaultPersonalEventColor,
                    true, recurrenceGroupId, request.RecurrenceEndDate);

                events.Add(userEvent);
                currentStart = currentStart.AddDays(7);
            }

            await _unitOfWork.Repository<UserCalendarEvent, Guid>().AddRangeAsync(events, cancellationToken);
        }
        else
        {
            var userEvent = UserCalendarEvent.Create(
                userId, request.Title,
                request.StartDateTime, request.EndDateTime,
                request.Description,
                request.Color ?? CalendarEventTypeColorMap.DefaultPersonalEventColor);

            events.Add(userEvent);
            await _unitOfWork.Repository<UserCalendarEvent, Guid>().AddAsync(userEvent, cancellationToken);
        }

        await _unitOfWork.SaveChangesAsync(cancellationToken);

        return events.Select(MapToResponse).ToList();
    }

    public async Task<UserCalendarEventResponse> UpdateEventAsync(
        Guid eventId, Guid userId, UpdateUserCalendarEventRequest request,
        CancellationToken cancellationToken = default)
    {
        var userEvent = await GetEventForUpdateOrThrowAsync(eventId, userId, cancellationToken);

        if (request.UpdateAllInGroup && userEvent.IsRecurring && userEvent.RecurrenceGroupId.HasValue)
        {
            var groupEvents = await _unitOfWork.Repository<UserCalendarEvent, Guid>()
                .GetAsync(e => e.RecurrenceGroupId == userEvent.RecurrenceGroupId
                    && e.UserId == userId
                    && e.StartDateTime >= DateTime.UtcNow, cancellationToken);

            foreach (var evt in groupEvents)
            {
                var evtForUpdate = await _unitOfWork.Repository<UserCalendarEvent, Guid>()
                    .GetByIdForUpdateAsync(evt.Id, cancellationToken);
                evtForUpdate?.UpdateDetails(request.Title, request.Description,
                    evt.StartDateTime, evt.EndDateTime,
                    request.Color ?? CalendarEventTypeColorMap.DefaultPersonalEventColor);
            }
        }
        else
        {
            userEvent.UpdateDetails(request.Title, request.Description,
                request.StartDateTime, request.EndDateTime,
                request.Color ?? CalendarEventTypeColorMap.DefaultPersonalEventColor);
        }

        await _unitOfWork.SaveChangesAsync(cancellationToken);

        return MapToResponse(userEvent);
    }

    public async Task DeleteEventAsync(
        Guid eventId, Guid userId, bool deleteAll = false,
        CancellationToken cancellationToken = default)
    {
        var userEvent = await GetEventForUpdateOrThrowAsync(eventId, userId, cancellationToken);

        if (deleteAll && userEvent.IsRecurring && userEvent.RecurrenceGroupId.HasValue)
        {
            var groupEvents = await _unitOfWork.Repository<UserCalendarEvent, Guid>()
                .GetAsync(e => e.RecurrenceGroupId == userEvent.RecurrenceGroupId
                    && e.UserId == userId, cancellationToken);

            foreach (var evt in groupEvents)
            {
                var evtForUpdate = await _unitOfWork.Repository<UserCalendarEvent, Guid>()
                    .GetByIdForUpdateAsync(evt.Id, cancellationToken);
                evtForUpdate?.MarkAsDeleted(userId.ToString());
            }
        }
        else
        {
            userEvent.MarkAsDeleted(userId.ToString());
        }

        await _unitOfWork.SaveChangesAsync(cancellationToken);
    }

    public async Task<List<AggregatedCalendarEventResponse>> GetAggregatedEventsAsync(
        Guid userId, int? year = null, int? month = null,
        CancellationToken cancellationToken = default)
    {
        // 1. Get all course IDs the user has access to (enrolled + created)
        var allCourseIds = await _userEnrolledCourseRepository
            .GetUserCourseIdsAsync(userId, cancellationToken);

        // Get course names for the response
        var courses = await _unitOfWork.Repository<Course, Guid>()
            .GetAsync(c => allCourseIds.Contains(c.Id), cancellationToken);

        var courseNameMap = courses.ToDictionary(c => c.Id, c => c.CourseName);

        var result = new List<AggregatedCalendarEventResponse>();

        // 2. Get course calendar events
        if (allCourseIds.Count > 0)
        {
            IReadOnlyList<CalendarEvent> courseEvents;

            if (year.HasValue && month.HasValue)
            {
                var startOfMonth = new DateTime(year.Value, month.Value, 1, 0, 0, 0, DateTimeKind.Utc);
                var endOfMonth = startOfMonth.AddMonths(1);

                courseEvents = await _unitOfWork.Repository<CalendarEvent, Guid>()
                    .GetAsync(e => allCourseIds.Contains(e.CourseId)
                        && e.StartDateTime < endOfMonth
                        && e.EndDateTime >= startOfMonth, cancellationToken);
            }
            else
            {
                courseEvents = await _unitOfWork.Repository<CalendarEvent, Guid>()
                    .GetAsync(e => allCourseIds.Contains(e.CourseId), cancellationToken);
            }

            result.AddRange(courseEvents.Select(e => new AggregatedCalendarEventResponse
            {
                Id = e.Id,
                Title = e.Title,
                Description = e.Description,
                StartDateTime = e.StartDateTime,
                EndDateTime = e.EndDateTime,
                Color = CalendarEventTypeColorMap.GetColor(e.EventType),
                EventSource = "course",
                CourseId = e.CourseId,
                CourseName = courseNameMap.TryGetValue(e.CourseId, out var name) ? name : null,
                EventType = e.EventType.ToString(),
                IsRecurring = e.IsRecurring,
                RecurrenceGroupId = e.RecurrenceGroupId
            }));
        }

        // 3. Get personal calendar events
        IReadOnlyList<UserCalendarEvent> personalEvents;

        if (year.HasValue && month.HasValue)
        {
            var startOfMonth = new DateTime(year.Value, month.Value, 1, 0, 0, 0, DateTimeKind.Utc);
            var endOfMonth = startOfMonth.AddMonths(1);

            personalEvents = await _unitOfWork.Repository<UserCalendarEvent, Guid>()
                .GetAsync(e => e.UserId == userId
                    && e.StartDateTime < endOfMonth
                    && e.EndDateTime >= startOfMonth, cancellationToken);
        }
        else
        {
            personalEvents = await _unitOfWork.Repository<UserCalendarEvent, Guid>()
                .GetAsync(e => e.UserId == userId, cancellationToken);
        }

        result.AddRange(personalEvents.Select(e => new AggregatedCalendarEventResponse
        {
            Id = e.Id,
            Title = e.Title,
            Description = e.Description,
            StartDateTime = e.StartDateTime,
            EndDateTime = e.EndDateTime,
            Color = e.Color ?? CalendarEventTypeColorMap.DefaultPersonalEventColor,
            EventSource = "personal",
            CourseId = null,
            CourseName = null,
            EventType = null,
            IsRecurring = e.IsRecurring,
            RecurrenceGroupId = e.RecurrenceGroupId
        }));

        return result.OrderBy(e => e.StartDateTime).ToList();
    }

    #region Private Helpers

    private async Task<UserCalendarEvent> GetEventForUpdateOrThrowAsync(Guid eventId, Guid userId, CancellationToken cancellationToken)
    {
        var userEvent = await _unitOfWork.Repository<UserCalendarEvent, Guid>()
            .GetByIdForUpdateAsync(eventId, cancellationToken);

        if (userEvent is null || userEvent.UserId != userId)
            throw NotFoundException.ForEntity<UserCalendarEvent>(eventId);

        if (userEvent.IsDeleted)
            throw new BusinessRuleException("EventDeleted", "This calendar event has been deleted.");

        return userEvent;
    }

    private static UserCalendarEventResponse MapToResponse(UserCalendarEvent e)
    {
        return new UserCalendarEventResponse
        {
            Id = e.Id,
            Title = e.Title,
            Description = e.Description,
            StartDateTime = e.StartDateTime,
            EndDateTime = e.EndDateTime,
            Color = e.Color ?? CalendarEventTypeColorMap.DefaultPersonalEventColor,
            IsRecurring = e.IsRecurring,
            RecurrenceGroupId = e.RecurrenceGroupId,
            CreatedOn = e.CreatedOn
        };
    }

    #endregion
}
