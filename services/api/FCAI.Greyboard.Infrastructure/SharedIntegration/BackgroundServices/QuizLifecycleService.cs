using FCAI.Greyboard.Domain.Entities.Classwork.Quiz;
using FCAI.Greyboard.Domain.Repositories;
using Greyboard.Application.Abstractions.Notifications.Services;
using Greyboard.Domain.Entities.CourseManagement;
using Greyboard.Domain.Entities.Notifications;
using Greyboard.Domain.Entities.Notifications.Enums;
using Microsoft.Extensions.DependencyInjection;
using Microsoft.Extensions.Hosting;
using Microsoft.Extensions.Logging;

namespace Greyboard.Infrastructure.SharedIntegration.BackgroundServices;

public class QuizLifecycleService : BackgroundService
{
    private readonly IServiceScopeFactory _scopeFactory;
    private readonly ILogger<QuizLifecycleService> _logger;

    public QuizLifecycleService(IServiceScopeFactory scopeFactory, ILogger<QuizLifecycleService> logger)
    {
        _scopeFactory = scopeFactory;
        _logger = logger;
    }

    protected override async Task ExecuteAsync(CancellationToken stoppingToken)
    {
        _logger.LogInformation("QuizLifecycleService is starting.");

        using var timer = new PeriodicTimer(TimeSpan.FromSeconds(10));

        try
        {
            while (await timer.WaitForNextTickAsync(stoppingToken))
            {
                await ProcessQuizLifecyclesAsync(stoppingToken);
            }
        }
        catch (OperationCanceledException)
        {
            _logger.LogInformation("QuizLifecycleService is stopping.");
        }
        catch (Exception ex)
        {
            _logger.LogError(ex, "An error occurred in QuizLifecycleService.");
        }
    }

    private async Task ProcessQuizLifecyclesAsync(CancellationToken stoppingToken)
    {
        try
        {
            using var scope = _scopeFactory.CreateScope();
            var unitOfWork = scope.ServiceProvider.GetRequiredService<IUnitOfWork>();
            var quizRepository = scope.ServiceProvider.GetRequiredService<IQuizRepository>();

            var currentTime = DateTime.UtcNow;

            var quizzesToLaunch = await quizRepository.GetPendingQuizzesReadyToLaunchAsync(currentTime, stoppingToken);
            
            foreach (var quiz in quizzesToLaunch)
            {
                _logger.LogInformation("Launching Quiz ID: {QuizId}", quiz.Id);
                quiz.Launch();
                quiz.LastModifiedOn = currentTime;
                quiz.LastModifiedBy = "System";
                unitOfWork.Repository<Quiz, Guid>().Update(quiz);
            }

            var quizzesToEnd = await quizRepository.GetLaunchedQuizzesReadyToEndAsync(currentTime, Quiz.GraceMinutes, stoppingToken);

            foreach (var quiz in quizzesToEnd)
            {
                _logger.LogInformation("Ending Quiz ID: {QuizId}", quiz.Id);
                quiz.End();
                quiz.LastModifiedOn = currentTime;
                quiz.LastModifiedBy = "System";
                unitOfWork.Repository<Quiz, Guid>().Update(quiz);
            }

            if (quizzesToLaunch.Count > 0 || quizzesToEnd.Count > 0)
            {
                await unitOfWork.SaveChangesAsync(stoppingToken);
                _logger.LogInformation("Processed {LaunchedCount} launched and {EndedCount} ended quizzes.", quizzesToLaunch.Count, quizzesToEnd.Count);

                if (quizzesToLaunch.Count > 0)
                {
                    var notificationService = scope.ServiceProvider.GetService<INotificationService>();
                    var notificationRepository = scope.ServiceProvider.GetService<INotificationRepository>();
                    if (notificationService is not null && notificationRepository is not null)
                    {
                        var courseRepository = unitOfWork.Repository<Course, Guid>();
                        foreach (var quiz in quizzesToLaunch)
                        {
                            try
                            {
                                var course = await courseRepository.GetByIdAsync(quiz.CourseId, stoppingToken);
                                if (course is null || course.IsDeleted) continue;

                                var exists = await notificationRepository.ExistsAsync(
                                    NotificationType.QuizLaunched,
                                    quiz.Id,
                                    quiz.CourseId,
                                    stoppingToken);
                                if (exists) continue;

                                var (title, message) = NotificationMessages.QuizLaunched(quiz.Title, course.CourseName);
                                await notificationService.CreateNotificationsForAcceptedStudentsAsync(
                                    quiz.CourseId,
                                    NotificationType.QuizLaunched,
                                    title,
                                    message,
                                    quiz.Id,
                                    stoppingToken);
                            }
                            catch (Exception ex)
                            {
                                _logger.LogError(ex, "Failed to dispatch QuizLaunched notification for Quiz {QuizId}.", quiz.Id);
                            }
                        }
                    }
                }
            }
        }
        catch (Exception ex)
        {
            _logger.LogError(ex, "Error processing quiz lifecycles.");
        }
    }
}
