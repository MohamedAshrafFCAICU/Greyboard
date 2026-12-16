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

    public NotificationService(
        IUnitOfWork unitOfWork,
        INotificationRepository notificationRepository,
        ICourseEnrollmentRepository enrollmentRepository,
        ILogger<NotificationService> logger)
    {
        _unitOfWork = unitOfWork;
        _notificationRepository = notificationRepository;
        _enrollmentRepository = enrollmentRepository;
        _logger = logger;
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
    }
}
