using FCAI.Greyboard.Domain.Repositories;
using Greyboard.Application.Abstractions.Calendar.DTOs;
using Greyboard.Application.Abstractions.Calendar.Services;
using INotificationService = Greyboard.Application.Abstractions.Notifications.Services.INotificationService;
using Greyboard.Application.CourseManagement.Helpers;
using Greyboard.Application.SharedKernel.Exceptions;
using Greyboard.Domain.Entities.Calendar;
using Greyboard.Domain.Entities.Calendar.Enums;
using Greyboard.Domain.Entities.Notifications;
using NotificationType = Greyboard.Domain.Entities.Notifications.Enums.NotificationType;
using Microsoft.Extensions.Logging;

namespace Greyboard.Application.Calendar.Services;

public class CourseCalendarService : ICourseCalendarService
{
    private readonly IUnitOfWork _unitOfWork;
    private readonly ICourseEnrollmentRepository _enrollmentRepository;
    private readonly INotificationService _notificationService;
    private readonly ILogger<CourseCalendarService> _logger;

    public CourseCalendarService(
        IUnitOfWork unitOfWork,
        ICourseEnrollmentRepository enrollmentRepository,
        INotificationService notificationService,
        ILogger<CourseCalendarService> logger)
    {
        _unitOfWork = unitOfWork;
        _enrollmentRepository = enrollmentRepository;
        _notificationService = notificationService;
        _logger = logger;
    }

    public async Task<List<CourseCalendarEventResponse>> CreateEventAsync(
        Guid courseId, Guid userId, CreateCourseCalendarEventRequest request,
        CancellationToken cancellationToken = default)
    {
        var course = await CourseHelper.GetCourseOrThrowAsync(_unitOfWork, courseId, cancellationToken);
        var enrollment = await CourseHelper.GetEnrollmentIfNotCreatorAsync(_enrollmentRepository, course, userId, cancellationToken);
        CourseHelper.EnsureInstructorAccess(course, userId, enrollment);

        var events = new List<CalendarEvent>();

        if (request.IsRecurring && request.RecurrenceEndDate.HasValue)
        {
            var recurrenceGroupId = Guid.NewGuid();
            var currentStart = request.StartDateTime;
            var duration = request.EndDateTime - request.StartDateTime;

            while (currentStart <= request.RecurrenceEndDate.Value)
            {
                var calendarEvent = CalendarEvent.Create(
                    courseId, userId, request.Title,
                    currentStart, currentStart.Add(duration),
                    request.EventType, request.Description,
                    true, recurrenceGroupId, request.RecurrenceEndDate);

                events.Add(calendarEvent);
                currentStart = currentStart.AddDays(7);
            }

            await _unitOfWork.Repository<CalendarEvent, Guid>().AddRangeAsync(events, cancellationToken);
        }
        else
        {
            var calendarEvent = CalendarEvent.Create(
                courseId, userId, request.Title,
                request.StartDateTime, request.EndDateTime,
                request.EventType, request.Description);

            events.Add(calendarEvent);
            await _unitOfWork.Repository<CalendarEvent, Guid>().AddAsync(calendarEvent, cancellationToken);
        }

        await _unitOfWork.SaveChangesAsync(cancellationToken);

        if (events.Count > 0)
        {
            try
            {
                var (notifTitle, notifMessage) = NotificationMessages.NewCalendarEvent(request.Title, course.CourseName);
                await _notificationService.CreateNotificationsForAcceptedStudentsAsync(
                    courseId,
                    NotificationType.NewCalendarEvent,
                    notifTitle,
                    notifMessage,
                    events[0].Id,
                    cancellationToken);
            }
            catch (Exception ex)
            {
                _logger.LogError(ex, "Failed to dispatch NewCalendarEvent notifications for course {CourseId}.", courseId);
            }
        }

        return events.Select(e => MapToResponse(e, userId.ToString())).ToList();
    }

    public async Task<CourseCalendarEventResponse> UpdateEventAsync(
        Guid courseId, Guid eventId, Guid userId, UpdateCourseCalendarEventRequest request,
        CancellationToken cancellationToken = default)
    {
        var course = await CourseHelper.GetCourseOrThrowAsync(_unitOfWork, courseId, cancellationToken);
        var enrollment = await CourseHelper.GetEnrollmentIfNotCreatorAsync(_enrollmentRepository, course, userId, cancellationToken);
        CourseHelper.EnsureInstructorAccess(course, userId, enrollment);

        var calendarEvent = await GetEventForUpdateOrThrowAsync(eventId, courseId, cancellationToken);

        if (calendarEvent.Source != CalendarEventSource.Manual)
            throw new BusinessRuleException("CannotEditAutoEvent", "Auto-generated events from quizzes and assignments cannot be edited manually.");

        if (request.UpdateAllInGroup && calendarEvent.IsRecurring && calendarEvent.RecurrenceGroupId.HasValue)
        {
            var groupEvents = await _unitOfWork.Repository<CalendarEvent, Guid>()
                .GetAsync(e => e.RecurrenceGroupId == calendarEvent.RecurrenceGroupId
                    && e.CourseId == courseId
                    && e.StartDateTime >= DateTime.UtcNow, cancellationToken);

            foreach (var evt in groupEvents)
            {
                var evtForUpdate = await _unitOfWork.Repository<CalendarEvent, Guid>()
                    .GetByIdForUpdateAsync(evt.Id, cancellationToken);
                evtForUpdate?.UpdateDetails(request.Title, request.Description,
                    evt.StartDateTime, evt.EndDateTime, request.EventType);
            }
        }
        else
        {
            calendarEvent.UpdateDetails(request.Title, request.Description,
                request.StartDateTime, request.EndDateTime, request.EventType);
        }

        await _unitOfWork.SaveChangesAsync(cancellationToken);

        return MapToResponse(calendarEvent, userId.ToString());
    }

    public async Task DeleteEventAsync(
        Guid courseId, Guid eventId, Guid userId, bool deleteAll = false,
        CancellationToken cancellationToken = default)
    {
        var course = await CourseHelper.GetCourseOrThrowAsync(_unitOfWork, courseId, cancellationToken);
        var enrollment = await CourseHelper.GetEnrollmentIfNotCreatorAsync(_enrollmentRepository, course, userId, cancellationToken);
        CourseHelper.EnsureInstructorAccess(course, userId, enrollment);

        var calendarEvent = await GetEventForUpdateOrThrowAsync(eventId, courseId, cancellationToken);

        if (calendarEvent.Source != CalendarEventSource.Manual)
            throw new BusinessRuleException("CannotDeleteAutoEvent", "Auto-generated events from quizzes and assignments cannot be deleted manually. Delete the quiz or assignment instead.");

        if (deleteAll && calendarEvent.IsRecurring && calendarEvent.RecurrenceGroupId.HasValue)
        {
            var groupEvents = await _unitOfWork.Repository<CalendarEvent, Guid>()
                .GetAsync(e => e.RecurrenceGroupId == calendarEvent.RecurrenceGroupId
                    && e.CourseId == courseId, cancellationToken);

            foreach (var evt in groupEvents)
            {
                var evtForUpdate = await _unitOfWork.Repository<CalendarEvent, Guid>()
                    .GetByIdForUpdateAsync(evt.Id, cancellationToken);
                evtForUpdate?.MarkAsDeleted(userId.ToString());
            }
        }
        else
        {
            calendarEvent.MarkAsDeleted(userId.ToString());
        }

        await _unitOfWork.SaveChangesAsync(cancellationToken);
    }

    public async Task<List<CourseCalendarEventResponse>> GetCourseEventsAsync(
        Guid courseId, Guid userId, int? year = null, int? month = null,
        CancellationToken cancellationToken = default)
    {
        var course = await CourseHelper.GetCourseOrThrowAsync(_unitOfWork, courseId, cancellationToken);
        var enrollment = await CourseHelper.GetEnrollmentIfNotCreatorAsync(_enrollmentRepository, course, userId, cancellationToken);
        CourseHelper.EnsureEnrolledAccess(course, userId, enrollment);

        IReadOnlyList<CalendarEvent> events;

        if (year.HasValue && month.HasValue)
        {
            var startOfMonth = new DateTime(year.Value, month.Value, 1, 0, 0, 0, DateTimeKind.Utc);
            var endOfMonth = startOfMonth.AddMonths(1);

            events = await _unitOfWork.Repository<CalendarEvent, Guid>()
                .GetAsync(e => e.CourseId == courseId
                    && e.StartDateTime < endOfMonth
                    && e.EndDateTime >= startOfMonth, cancellationToken);
        }
        else
        {
            events = await _unitOfWork.Repository<CalendarEvent, Guid>()
                .GetAsync(e => e.CourseId == courseId, cancellationToken);
        }

        return events
            .OrderBy(e => e.StartDateTime)
            .Select(e => MapToResponse(e, e.CreatedBy))
            .ToList();
    }

    public async Task<CourseCalendarEventResponse> GetEventByIdAsync(
        Guid courseId, Guid eventId, Guid userId,
        CancellationToken cancellationToken = default)
    {
        var course = await CourseHelper.GetCourseOrThrowAsync(_unitOfWork, courseId, cancellationToken);
        var enrollment = await CourseHelper.GetEnrollmentIfNotCreatorAsync(_enrollmentRepository, course, userId, cancellationToken);
        CourseHelper.EnsureEnrolledAccess(course, userId, enrollment);

        var calendarEvent = await _unitOfWork.Repository<CalendarEvent, Guid>()
            .GetByIdAsync(eventId, cancellationToken);

        if (calendarEvent is null || calendarEvent.CourseId != courseId || calendarEvent.IsDeleted)
            throw NotFoundException.ForEntity<CalendarEvent>(eventId);

        return MapToResponse(calendarEvent, calendarEvent.CreatedBy);
    }

    #region Auto-sync methods

    public async Task SyncQuizEventAsync(
        Guid courseId, Guid userId, Guid quizId, string title,
        DateTime startDateTime, int durationMinutes,
        CancellationToken cancellationToken = default)
    {
        try
        {
            var existing = await _unitOfWork.Repository<CalendarEvent, Guid>()
                .GetFirstOrDefaultAsync(e => e.CourseId == courseId
                    && e.LinkedEntityId == quizId
                    && e.Source == CalendarEventSource.AutoQuiz, cancellationToken);

            if (existing is not null)
            {
                var existingForUpdate = await _unitOfWork.Repository<CalendarEvent, Guid>()
                    .GetByIdForUpdateAsync(existing.Id, cancellationToken);

                existingForUpdate?.UpdateLinkedDates(
                    startDateTime,
                    startDateTime.AddMinutes(durationMinutes),
                    title);
            }
            else
            {
                var calendarEvent = CalendarEvent.CreateFromQuiz(
                    courseId, userId, quizId, title,
                    startDateTime, durationMinutes);

                await _unitOfWork.Repository<CalendarEvent, Guid>().AddAsync(calendarEvent, cancellationToken);
            }

            await _unitOfWork.SaveChangesAsync(cancellationToken);
        }
        catch (Exception ex)
        {
            _logger.LogError(ex, "Failed to sync quiz calendar event for QuizId={QuizId}, CourseId={CourseId}", quizId, courseId);
        }
    }

    public async Task SyncAssignmentEventAsync(
        Guid courseId, Guid userId, Guid assignmentId, string title, DateTime dueDate,
        CancellationToken cancellationToken = default)
    {
        try
        {
            var existing = await _unitOfWork.Repository<CalendarEvent, Guid>()
                .GetFirstOrDefaultAsync(e => e.CourseId == courseId
                    && e.LinkedEntityId == assignmentId
                    && e.Source == CalendarEventSource.AutoAssignment, cancellationToken);

            if (existing is not null)
            {
                var existingForUpdate = await _unitOfWork.Repository<CalendarEvent, Guid>()
                    .GetByIdForUpdateAsync(existing.Id, cancellationToken);

                existingForUpdate?.UpdateLinkedDates(dueDate, dueDate, title);
            }
            else
            {
                var calendarEvent = CalendarEvent.CreateFromAssignment(
                    courseId, userId, assignmentId, title, dueDate);

                await _unitOfWork.Repository<CalendarEvent, Guid>().AddAsync(calendarEvent, cancellationToken);
            }

            await _unitOfWork.SaveChangesAsync(cancellationToken);
        }
        catch (Exception ex)
        {
            _logger.LogError(ex, "Failed to sync assignment calendar event for AssignmentId={AssignmentId}, CourseId={CourseId}", assignmentId, courseId);
        }
    }

    public async Task RemoveLinkedEventAsync(
        Guid courseId, Guid linkedEntityId,
        CancellationToken cancellationToken = default)
    {
        try
        {
            var existing = await _unitOfWork.Repository<CalendarEvent, Guid>()
                .GetFirstOrDefaultAsync(e => e.CourseId == courseId
                    && e.LinkedEntityId == linkedEntityId, cancellationToken);

            if (existing is not null)
            {
                var existingForUpdate = await _unitOfWork.Repository<CalendarEvent, Guid>()
                    .GetByIdForUpdateAsync(existing.Id, cancellationToken);

                existingForUpdate?.MarkAsDeleted("System");
                await _unitOfWork.SaveChangesAsync(cancellationToken);
            }
        }
        catch (Exception ex)
        {
            _logger.LogError(ex, "Failed to remove linked calendar event for LinkedEntityId={LinkedEntityId}, CourseId={CourseId}", linkedEntityId, courseId);
        }
    }

    #endregion

    #region Private Helpers

    private async Task<CalendarEvent> GetEventForUpdateOrThrowAsync(Guid eventId, Guid courseId, CancellationToken cancellationToken)
    {
        var calendarEvent = await _unitOfWork.Repository<CalendarEvent, Guid>()
            .GetByIdForUpdateAsync(eventId, cancellationToken);

        if (calendarEvent is null || calendarEvent.CourseId != courseId)
            throw NotFoundException.ForEntity<CalendarEvent>(eventId);

        if (calendarEvent.IsDeleted)
            throw new BusinessRuleException("EventDeleted", "This calendar event has been deleted.");

        return calendarEvent;
    }

    private static CourseCalendarEventResponse MapToResponse(CalendarEvent e, string createdByUserName)
    {
        return new CourseCalendarEventResponse
        {
            Id = e.Id,
            Title = e.Title,
            Description = e.Description,
            StartDateTime = e.StartDateTime,
            EndDateTime = e.EndDateTime,
            EventType = e.EventType.ToString(),
            Source = e.Source.ToString(),
            LinkedEntityId = e.LinkedEntityId,
            Color = CalendarEventTypeColorMap.GetColor(e.EventType),
            IsRecurring = e.IsRecurring,
            RecurrenceGroupId = e.RecurrenceGroupId,
            CreatedByUserName = createdByUserName,
            CreatedOn = e.CreatedOn
        };
    }

    #endregion
}
