using FCAI.Greyboard.Domain.Repositories;
using Greyboard.Application.Abstractions.Notifications.DTOs;
using Greyboard.Application.Abstractions.Notifications.Services;
using Greyboard.Application.CourseManagement.Helpers;
using Greyboard.Application.SharedKernel.Exceptions;
using Greyboard.Domain.Entities.Notifications;
using Greyboard.Domain.Entities.Notifications.Enums;
using Microsoft.Extensions.Logging;

namespace Greyboard.Application.Notifications.Services;

public class NotificationService : INotificationService
{
    private readonly IUnitOfWork _unitOfWork;
    private readonly INotificationRepository _notificationRepository;
    private readonly ICourseEnrollmentRepository _enrollmentRepository;
    private readonly ILogger<NotificationService> _logger;
    private readonly IPushNotificationService? _pushNotificationService;

    public NotificationService(
        IUnitOfWork unitOfWork,
        INotificationRepository notificationRepository,
        ICourseEnrollmentRepository enrollmentRepository,
        ILogger<NotificationService> logger,
        IPushNotificationService? pushNotificationService = null)
    {
        _unitOfWork = unitOfWork;
        _notificationRepository = notificationRepository;
        _enrollmentRepository = enrollmentRepository;
        _logger = logger;
        _pushNotificationService = pushNotificationService;
    }

    public async Task<List<NotificationResponse>> GetTopNotificationsAsync(Guid userId, int limit, CancellationToken cancellationToken = default)
    {
        var notifications = await _notificationRepository.GetTopNotificationsAsync(userId, limit, cancellationToken);

        return notifications.Select(n => new NotificationResponse(
            n.Id,
            n.UserId,
            n.CourseId,
            n.CourseName,
            n.Type.ToString(),
            n.Title,
            n.Message,
            n.IsRead,
            n.ResourceId,
            n.CreatedOn
        )).ToList();
    }

    public async Task ReadNotificationAsync(Guid userId, Guid notificationId, CancellationToken cancellationToken = default)
    {
        var notification = await _unitOfWork.Repository<Notification, Guid>().GetByIdForUpdateAsync(notificationId, cancellationToken);

        if (notification is null || notification.IsDeleted)
            throw NotFoundException.ForEntity<Notification>(notificationId);

        if (notification.UserId != userId)
            throw new ForbiddenException("You are not authorized to mark this notification as read.");

        notification.MarkAsRead();

        await _unitOfWork.SaveChangesAsync(cancellationToken);
    }

    public async Task ReadAllNotificationsAsync(Guid userId, CancellationToken cancellationToken = default)
    {
        await _notificationRepository.MarkAllAsReadAsync(userId, cancellationToken);
        await _unitOfWork.SaveChangesAsync(cancellationToken);
    }

    public async Task<DeviceTokenResponse> RegisterDeviceTokenAsync(Guid userId, RegisterDeviceTokenRequest request, CancellationToken cancellationToken = default)
    {
        ArgumentNullException.ThrowIfNull(request);

        var token = request.Token?.Trim();
        if (string.IsNullOrWhiteSpace(token))
            throw new BadRequestException("Device push token is required.");

        if (token.Length > 512)
            throw new BadRequestException("Device push token exceeds maximum length of 512 characters.");

        if (!Enum.TryParse<DevicePlatform>(request.Platform, ignoreCase: true, out var platform))
            platform = DevicePlatform.Android;

        var repo = _unitOfWork.Repository<UserDeviceToken, Guid>();
        var existingTokens = await repo.GetAsync(t => t.Token == token, cancellationToken);
        var existing = existingTokens.FirstOrDefault();

        UserDeviceToken entity;
        if (existing is not null)
        {
            var tracked = await repo.GetByIdForUpdateAsync(existing.Id, cancellationToken) ?? existing;
            tracked.ReassignOrRefresh(userId, platform, request.DeviceId);
            entity = tracked;
        }
        else
        {
            entity = UserDeviceToken.Create(userId, token, platform, request.DeviceId);
            await repo.AddAsync(entity, cancellationToken);
        }

        await _unitOfWork.SaveChangesAsync(cancellationToken);

        return new DeviceTokenResponse(entity.Id, entity.Platform.ToString(), entity.DeviceId, entity.IsActive, entity.LastUsedAt);
    }

    public async Task UnregisterDeviceTokenAsync(Guid userId, string token, CancellationToken cancellationToken = default)
    {
        var trimmed = token?.Trim();
        if (string.IsNullOrWhiteSpace(trimmed))
            throw new BadRequestException("Device push token is required.");

        var repo = _unitOfWork.Repository<UserDeviceToken, Guid>();
        var matches = await repo.GetAsync(t => t.Token == trimmed && t.UserId == userId, cancellationToken);
        var existing = matches.FirstOrDefault();
        if (existing is null)
            return;

        var tracked = await repo.GetByIdForUpdateAsync(existing.Id, cancellationToken) ?? existing;
        tracked.Deactivate();
        await _unitOfWork.SaveChangesAsync(cancellationToken);
    }

    public async Task CreateNotificationsForAcceptedStudentsAsync(Guid courseId, NotificationType type, string title, string message, Guid? resourceId = null, CancellationToken cancellationToken = default)
    {
        var course = await CourseHelper.GetCourseOrThrowAsync(_unitOfWork, courseId, cancellationToken);
        var enrollments = await _enrollmentRepository.GetAcceptedEnrollmentsAsync(courseId, cancellationToken);
        
        var studentIds = enrollments
            .Where(e => e.Role == Domain.Entities.CourseManagement.Enums.CourseRole.Student)
            .Select(e => e.UserId)
            .ToList();

        if (!studentIds.Any()) return;

        var notifications = studentIds.Select(studentId => Notification.Create(
            studentId,
            courseId,
            course.CourseName,
            type,
            title,
            message,
            resourceId
        )).ToList();

        await _notificationRepository.CreateManyAsync(notifications, cancellationToken);
        await _unitOfWork.SaveChangesAsync(cancellationToken);

        await DispatchPushNotificationsAsync(notifications, cancellationToken);
    }

    public async Task CreateNotificationsForInstructorsAsync(Guid courseId, NotificationType type, string title, string message, Guid? resourceId = null, CancellationToken cancellationToken = default)
    {
        var course = await CourseHelper.GetCourseOrThrowAsync(_unitOfWork, courseId, cancellationToken);
        var enrollments = await _enrollmentRepository.GetAcceptedEnrollmentsAsync(courseId, cancellationToken);
        
        var instructorIds = enrollments
            .Where(e => e.Role == Domain.Entities.CourseManagement.Enums.CourseRole.Instructor)
            .Select(e => e.UserId)
            .ToList();

        instructorIds.Add(course.CreatorId);
        
        var uniqueInstructorIds = instructorIds.Distinct().ToList();

        if (!uniqueInstructorIds.Any()) return;

        var notifications = uniqueInstructorIds.Select(instructorId => Notification.Create(
            instructorId,
            courseId,
            course.CourseName,
            type,
            title,
            message,
            resourceId
        )).ToList();

        await _notificationRepository.CreateManyAsync(notifications, cancellationToken);
        await _unitOfWork.SaveChangesAsync(cancellationToken);

        await DispatchPushNotificationsAsync(notifications, cancellationToken);
    }

    public async Task CreateNotificationForUserAsync(Guid userId, Guid courseId, NotificationType type, string title, string message, Guid? resourceId = null, CancellationToken cancellationToken = default)
    {
        var course = await CourseHelper.GetCourseOrThrowAsync(_unitOfWork, courseId, cancellationToken);

        var notification = Notification.Create(
            userId,
            courseId,
            course.CourseName,
            type,
            title,
            message,
            resourceId
        );

        await _unitOfWork.Repository<Notification, Guid>().AddAsync(notification, cancellationToken);
        await _unitOfWork.SaveChangesAsync(cancellationToken);

        await DispatchPushNotificationsAsync([notification], cancellationToken);
    }

    private async Task DispatchPushNotificationsAsync(List<Notification> notifications, CancellationToken cancellationToken)
    {
        if (_pushNotificationService is null || notifications.Count == 0)
            return;

        try
        {
            var userIds = notifications.Select(n => n.UserId).Distinct().ToList();
            var tokenRepo = _unitOfWork.Repository<UserDeviceToken, Guid>();
            if (tokenRepo is null)
                return;

            var activeTokens = await tokenRepo.GetAsync(
                t => userIds.Contains(t.UserId) && t.IsActive && !t.IsDeleted,
                cancellationToken);

            if (activeTokens is null || activeTokens.Count == 0)
                return;

            var first = notifications[0];
            var payload = new PushNotificationPayload
            {
                NotificationId = notifications.Count == 1 ? first.Id : null,
                CourseId = first.CourseId,
                CourseName = first.CourseName,
                Type = first.Type.ToString(),
                Title = first.Title,
                Body = first.Message,
                ResourceId = first.ResourceId
            };

            var tokenStrings = activeTokens.Select(t => t.Token).Distinct().ToList();
            var sendResult = await _pushNotificationService.SendToTokensAsync(tokenStrings, payload, cancellationToken);

            if (sendResult.InvalidTokens.Count > 0)
            {
                var invalidSet = new HashSet<string>(sendResult.InvalidTokens, StringComparer.Ordinal);
                foreach (var stale in activeTokens.Where(t => invalidSet.Contains(t.Token)))
                {
                    var tracked = await tokenRepo.GetByIdForUpdateAsync(stale.Id, cancellationToken);
                    tracked?.Deactivate();
                }

                await _unitOfWork.SaveChangesAsync(cancellationToken);
            }
        }
        catch (Exception ex)
        {
            _logger.LogWarning(ex, "Push notification dispatch failed for {Count} notification(s); in-app notifications were saved.", notifications.Count);
        }
    }
}
