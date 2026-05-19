using Greyboard.Domain.Entities.Classwork;
using Greyboard.Domain.SharedKernel.Interfaces;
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

        using var timer = new PeriodicTimer(TimeSpan.FromSeconds(30));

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

            // 1. Check for Pending quizzes to Launch
            var quizzesToLaunch = await quizRepository.GetPendingQuizzesReadyToLaunchAsync(currentTime, stoppingToken);
            
            foreach (var quiz in quizzesToLaunch)
            {
                _logger.LogInformation("Launching Quiz ID: {QuizId}", quiz.Id);
                quiz.Launch();
                quiz.LastModifiedOn = currentTime;
                quiz.LastModifiedBy = "System";
                unitOfWork.Repository<Quiz, Guid>().Update(quiz);
            }

            // 2. Check for Launched quizzes to End
            const int graceMinutes = 2; // Matches GraceMinutes in Quiz entity
            var quizzesToEnd = await quizRepository.GetLaunchedQuizzesReadyToEndAsync(currentTime, graceMinutes, stoppingToken);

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
            }
        }
        catch (Exception ex)
        {
            _logger.LogError(ex, "Error processing quiz lifecycles.");
        }
    }
}
