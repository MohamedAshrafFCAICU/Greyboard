using Greyboard.Application.Abstractions.Notifications.Services;
using Greyboard.Domain.Entities.Notifications.Enums;
using Greyboard.Domain.Entities.Notifications;
using Microsoft.Extensions.DependencyInjection;
using Microsoft.Extensions.Hosting;
using Microsoft.Extensions.Logging;
using FCAI.Greyboard.Domain.Entities.Classwork.Assignment;
using FCAI.Greyboard.Domain.Entities.Classwork.Quiz;
using FCAI.Greyboard.Domain.Repositories;

namespace Greyboard.Infrastructure.BackgroundJobs;

public class NotificationBackgroundService : BackgroundService
{
    private readonly IServiceProvider _serviceProvider;
    private readonly ILogger<NotificationBackgroundService> _logger;
    private readonly TimeSpan _checkInterval = TimeSpan.FromMinutes(1);

    public NotificationBackgroundService(
        IServiceProvider serviceProvider,
        ILogger<NotificationBackgroundService> logger)
    {
        _serviceProvider = serviceProvider;
        _logger = logger;
    }

    protected override async Task ExecuteAsync(CancellationToken stoppingToken)
    {
        _logger.LogInformation("NotificationBackgroundService is starting.");

        while (!stoppingToken.IsCancellationRequested)
        {
            try
            {
                await CheckUpcomingDeadlinesAsync(stoppingToken);
                await CheckExceededDeadlinesAsync(stoppingToken);
            }
            catch (Exception ex)
            {
                _logger.LogError(ex, "Error occurred executing NotificationBackgroundService.");
            }

            await Task.Delay(_checkInterval, stoppingToken);
        }
    }

    private async Task CheckUpcomingDeadlinesAsync(CancellationToken cancellationToken)
    {
        using var scope = _serviceProvider.CreateScope();
        var unitOfWork = scope.ServiceProvider.GetRequiredService<IUnitOfWork>();
        var notificationService = scope.ServiceProvider.GetRequiredService<INotificationService>();
        var notificationRepository = scope.ServiceProvider.GetRequiredService<INotificationRepository>();

        var upcomingDeadlineThreshold = DateTime.UtcNow.AddDays(1);
        var now = DateTime.UtcNow;

        var assignments = await unitOfWork.Repository<Assignment, Guid>()
            .GetAsync(
                a => a.DueDate > now && a.DueDate <= upcomingDeadlineThreshold && !a.IsDeleted,
                cancellationToken);

        var courseRepository = unitOfWork.Repository<Greyboard.Domain.Entities.CourseManagement.Course, Guid>();

        foreach (var assignment in assignments)
        {
            var course = await courseRepository.GetByIdAsync(assignment.CourseId, cancellationToken);
            if (course is null || course.IsDeleted)
            {
                _logger.LogWarning("Skipping notification for assignment {AssignmentId}: course {CourseId} not found or deleted.", assignment.Id, assignment.CourseId);
                continue;
            }

            var exists = await notificationRepository.ExistsAsync(NotificationType.AssignmentDeadlineReminder, assignment.Id, assignment.CourseId, cancellationToken);
            if (exists)
                continue;

            var (title, message) = NotificationMessages.AssignmentDeadlineReminder(assignment.Title, course.CourseName);
            
            try
            {
                await notificationService.CreateNotificationsForAcceptedStudentsAsync(
                    assignment.CourseId,
                    NotificationType.AssignmentDeadlineReminder,
                    title,
                    message,
                    assignment.Id,
                    cancellationToken);
            }
            catch (Exception ex)
            {
                _logger.LogError(ex, "Failed to create deadline reminder notifications for assignment {AssignmentId} in course {CourseId}.", assignment.Id, assignment.CourseId);
            }
        }
    }

    private async Task CheckExceededDeadlinesAsync(CancellationToken cancellationToken)
    {
        using var scope = _serviceProvider.CreateScope();
        var unitOfWork = scope.ServiceProvider.GetRequiredService<IUnitOfWork>();
        var notificationService = scope.ServiceProvider.GetRequiredService<INotificationService>();
        var notificationRepository = scope.ServiceProvider.GetRequiredService<INotificationRepository>();

        var now = DateTime.UtcNow;
        var pastDeadlineThreshold = now.AddDays(-3);

        var assignments = await unitOfWork.Repository<Assignment, Guid>()
            .GetAsync(
                a => a.DueDate < now && a.DueDate >= pastDeadlineThreshold && !a.IsDeleted,
                cancellationToken);

        var courseRepository = unitOfWork.Repository<Greyboard.Domain.Entities.CourseManagement.Course, Guid>();

        foreach (var assignment in assignments)
        {
            var course = await courseRepository.GetByIdAsync(assignment.CourseId, cancellationToken);
            if (course is null || course.IsDeleted)
            {
                _logger.LogWarning("Skipping notification for assignment {AssignmentId}: course {CourseId} not found or deleted.", assignment.Id, assignment.CourseId);
                continue;
            }

            var exists = await notificationRepository.ExistsAsync(NotificationType.DeadlineExceededForGrading, assignment.Id, assignment.CourseId, cancellationToken);
            if (exists)
                continue;

            var (title, message) = NotificationMessages.DeadlineExceededForGrading(assignment.Title, course.CourseName);
            
            try
            {
                await notificationService.CreateNotificationsForInstructorsAsync(
                    assignment.CourseId,
                    NotificationType.DeadlineExceededForGrading,
                    title,
                    message,
                    assignment.Id,
                    cancellationToken);
            }
            catch (Exception ex)
            {
                _logger.LogError(ex, "Failed to create deadline exceeded notifications for assignment {AssignmentId} in course {CourseId}.", assignment.Id, assignment.CourseId);
            }
        }

        var quizThreshold = pastDeadlineThreshold.AddDays(-1);
        var quizzes = await unitOfWork.Repository<Quiz, Guid>()
            .GetAsync(
                q => !q.IsDeleted && q.StartDateTime >= quizThreshold && q.StartDateTime <= now,
                cancellationToken);

        var expiredQuizzes = quizzes.Where(q => q.EndDateTime < now && q.EndDateTime >= pastDeadlineThreshold).ToList();

        foreach (var quiz in expiredQuizzes)
        {
            var course = await courseRepository.GetByIdAsync(quiz.CourseId, cancellationToken);
            if (course is null || course.IsDeleted)
            {
                _logger.LogWarning("Skipping notification for quiz {QuizId}: course {CourseId} not found or deleted.", quiz.Id, quiz.CourseId);
                continue;
            }

            var exists = await notificationRepository.ExistsAsync(NotificationType.DeadlineExceededForGrading, quiz.Id, quiz.CourseId, cancellationToken);
            if (exists)
                continue;

            var (title, message) = NotificationMessages.DeadlineExceededForGrading(quiz.Title, course.CourseName);
            
            try
            {
                await notificationService.CreateNotificationsForInstructorsAsync(
                    quiz.CourseId,
                    NotificationType.DeadlineExceededForGrading,
                    title,
                    message,
                    quiz.Id,
                    cancellationToken);
            }
            catch (Exception ex)
            {
                _logger.LogError(ex, "Failed to create deadline exceeded notifications for quiz {QuizId} in course {CourseId}.", quiz.Id, quiz.CourseId);
            }
        }
    }
}
