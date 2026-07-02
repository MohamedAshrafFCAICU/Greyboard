using Greyboard.Application.Abstractions.Notifications.Services;
using Greyboard.Domain.Entities.Classwork;
using Greyboard.Domain.Entities.Notifications.Enums;
using Greyboard.Domain.Entities.Notifications;
using Greyboard.Domain.SharedKernel.Interfaces;
using Microsoft.Extensions.DependencyInjection;
using Microsoft.Extensions.Hosting;
using Microsoft.Extensions.Logging;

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
        var notificationRepository = scope.ServiceProvider.GetRequiredService<Greyboard.Domain.SharedKernel.Interfaces.INotificationRepository>();

        var upcomingDeadlineThreshold = DateTime.UtcNow.AddDays(1);
        var now = DateTime.UtcNow;

        var assignments = await unitOfWork.Repository<Assignment, Guid>()
            .GetAsync(
                a => a.DueDate > now && a.DueDate <= upcomingDeadlineThreshold && !a.IsDeleted,
                cancellationToken);

        var courseRepository = unitOfWork.Repository<Greyboard.Domain.Entities.CourseManagement.Course, Guid>();

        foreach (var assignment in assignments)
        {
            var exists = await notificationRepository.ExistsAsync(NotificationType.AssignmentDeadlineReminder, assignment.Id, assignment.CourseId, cancellationToken);
            if (exists)
                continue;

            var course = await courseRepository.GetByIdAsync(assignment.CourseId, cancellationToken);
            var courseName = course?.CourseName ?? "Unknown Course";

            var (title, message) = NotificationMessages.AssignmentDeadlineReminder(assignment.Title, courseName);
            
            await notificationService.CreateNotificationsForAcceptedStudentsAsync(
                assignment.CourseId,
                NotificationType.AssignmentDeadlineReminder,
                title,
                message,
                assignment.Id,
                cancellationToken);
        }
    }

    private async Task CheckExceededDeadlinesAsync(CancellationToken cancellationToken)
    {
        using var scope = _serviceProvider.CreateScope();
        var unitOfWork = scope.ServiceProvider.GetRequiredService<IUnitOfWork>();
        var notificationService = scope.ServiceProvider.GetRequiredService<INotificationService>();
        var notificationRepository = scope.ServiceProvider.GetRequiredService<Greyboard.Domain.SharedKernel.Interfaces.INotificationRepository>();

        var now = DateTime.UtcNow;
        var pastDeadlineThreshold = now.AddDays(-3);

        var assignments = await unitOfWork.Repository<Assignment, Guid>()
            .GetAsync(
                a => a.DueDate < now && a.DueDate >= pastDeadlineThreshold && !a.IsDeleted,
                cancellationToken);

        var courseRepository = unitOfWork.Repository<Greyboard.Domain.Entities.CourseManagement.Course, Guid>();

        foreach (var assignment in assignments)
        {
            var exists = await notificationRepository.ExistsAsync(NotificationType.DeadlineExceededForGrading, assignment.Id, assignment.CourseId, cancellationToken);
            if (exists)
                continue;

            var course = await courseRepository.GetByIdAsync(assignment.CourseId, cancellationToken);
            var courseName = course?.CourseName ?? "Unknown Course";

            var (title, message) = NotificationMessages.DeadlineExceededForGrading(assignment.Title, courseName);
            
            await notificationService.CreateNotificationsForInstructorsAsync(
                assignment.CourseId,
                NotificationType.DeadlineExceededForGrading,
                title,
                message,
                assignment.Id,
                cancellationToken);
        }

        // Quiz Check
        var quizThreshold = pastDeadlineThreshold.AddDays(-1);
        var quizzes = await unitOfWork.Repository<Quiz, Guid>()
            .GetAsync(
                q => !q.IsDeleted && q.StartDateTime >= quizThreshold && q.StartDateTime <= now,
                cancellationToken);

        var expiredQuizzes = quizzes.Where(q => q.EndDateTime < now && q.EndDateTime >= pastDeadlineThreshold).ToList();

        foreach (var quiz in expiredQuizzes)
        {
            var exists = await notificationRepository.ExistsAsync(NotificationType.DeadlineExceededForGrading, quiz.Id, quiz.CourseId, cancellationToken);
            if (exists)
                continue;

            var course = await courseRepository.GetByIdAsync(quiz.CourseId, cancellationToken);
            var courseName = course?.CourseName ?? "Unknown Course";

            var (title, message) = NotificationMessages.DeadlineExceededForGrading(quiz.Title, courseName);
            
            await notificationService.CreateNotificationsForInstructorsAsync(
                quiz.CourseId,
                NotificationType.DeadlineExceededForGrading,
                title,
                message,
                quiz.Id,
                cancellationToken);
        }
    }
}
