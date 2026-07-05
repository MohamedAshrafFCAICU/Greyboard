using FCAI.Greyboard.Domain.Entities.Classwork.Assignment;
using FCAI.Greyboard.Domain.Entities.Classwork.Attendance;
using FCAI.Greyboard.Domain.Entities.Classwork.Quiz;
using FCAI.Greyboard.Domain.Repositories;
using Greyboard.Domain.Entities.Announcement;
using Greyboard.Domain.Entities.CourseManagement;
using Greyboard.Domain.Entities.CourseManagement.Enums;
using Microsoft.Extensions.DependencyInjection;
using Microsoft.Extensions.Hosting;
using Microsoft.Extensions.Logging;

namespace Greyboard.Infrastructure.BackgroundJobs;

public class CourseArchivingBackgroundService : BackgroundService
{
    private readonly IServiceProvider _serviceProvider;
    private readonly ILogger<CourseArchivingBackgroundService> _logger;
    private readonly TimeSpan _checkInterval = TimeSpan.FromHours(24);

    public CourseArchivingBackgroundService(
        IServiceProvider serviceProvider,
        ILogger<CourseArchivingBackgroundService> logger)
    {
        _serviceProvider = serviceProvider;
        _logger = logger;
    }

    protected override async Task ExecuteAsync(CancellationToken stoppingToken)
    {
        _logger.LogInformation("Course Archiving Background Service started.");

        while (!stoppingToken.IsCancellationRequested)
        {
            try
            {
                await ArchiveInactiveCoursesAsync(stoppingToken);
            }
            catch (Exception ex)
            {
                _logger.LogError(ex, "Error occurred while processing course archiving.");
            }

            await Task.Delay(_checkInterval, stoppingToken);
        }

        _logger.LogInformation("Course Archiving Background Service stopped.");
    }

    private async Task ArchiveInactiveCoursesAsync(CancellationToken cancellationToken)
    {
        using var scope = _serviceProvider.CreateScope();
        var unitOfWork = scope.ServiceProvider.GetRequiredService<IUnitOfWork>();

        _logger.LogInformation("Starting to process inactive courses for archiving...");

        var threeMonthsAgo = DateTime.UtcNow.AddMonths(-3);

        var activeCourses = await unitOfWork.Repository<Course, Guid>()
            .GetAsync(c => c.Status == CourseStatus.Active && !c.IsDeleted && c.CreatedOn <= threeMonthsAgo, cancellationToken);

        if (!activeCourses.Any())
        {
            _logger.LogInformation("No active courses found.");
            return;
        }

        var activeCourseIds = activeCourses.Select(c => c.Id).ToList();

        var recentAssignments = await unitOfWork.Repository<Assignment, Guid>()
            .GetAsync(a => activeCourseIds.Contains(a.CourseId) && !a.IsDeleted && a.CreatedOn >= threeMonthsAgo, cancellationToken);
        var activeCourseIdsWithAssignments = recentAssignments.Select(a => a.CourseId).Distinct().ToHashSet();

        var recentQuizzes = await unitOfWork.Repository<Quiz, Guid>()
            .GetAsync(q => activeCourseIds.Contains(q.CourseId) && !q.IsDeleted && q.CreatedOn >= threeMonthsAgo, cancellationToken);
        var activeCourseIdsWithQuizzes = recentQuizzes.Select(q => q.CourseId).Distinct().ToHashSet();

        var recentAnnouncements = await unitOfWork.Repository<Announcement, Guid>()
            .GetAsync(a => activeCourseIds.Contains(a.CourseId) && !a.IsDeleted && a.CreatedOn >= threeMonthsAgo, cancellationToken);
        var activeCourseIdsWithAnnouncements = recentAnnouncements.Select(a => a.CourseId).Distinct().ToHashSet();

        var recentAttendances = await unitOfWork.Repository<Attendance, Guid>()
            .GetAsync(a => activeCourseIds.Contains(a.CourseId) && !a.IsDeleted && a.CreatedOn >= threeMonthsAgo, cancellationToken);
        var activeCourseIdsWithAttendances = recentAttendances.Select(a => a.CourseId).Distinct().ToHashSet();

        var recentModules = await unitOfWork.Repository<MaterialModule, Guid>()
            .GetAsync(m => activeCourseIds.Contains(m.CourseId) && !m.IsDeleted && m.CreatedOn >= threeMonthsAgo, cancellationToken);
        var activeCourseIdsWithRecentModules = recentModules.Select(m => m.CourseId).Distinct().ToHashSet();

        var allActiveModules = await unitOfWork.Repository<MaterialModule, Guid>()
            .GetAsync(m => activeCourseIds.Contains(m.CourseId) && !m.IsDeleted, cancellationToken);
        var moduleToCourseMap = allActiveModules.ToDictionary(m => m.Id, m => m.CourseId);
        var activeModuleIds = moduleToCourseMap.Keys.ToList();

        var recentMaterials = await unitOfWork.Repository<CourseMaterial, Guid>()
            .GetAsync(m => activeModuleIds.Contains(m.ModuleId) && !m.IsDeleted && m.CreatedOn >= threeMonthsAgo, cancellationToken);
        var activeCourseIdsWithRecentMaterials = recentMaterials
            .Select(m => moduleToCourseMap[m.ModuleId])
            .Distinct()
            .ToHashSet();

        var coursesToArchive = activeCourses.Where(c => 
            !activeCourseIdsWithAssignments.Contains(c.Id) &&
            !activeCourseIdsWithQuizzes.Contains(c.Id) &&
            !activeCourseIdsWithAnnouncements.Contains(c.Id) &&
            !activeCourseIdsWithAttendances.Contains(c.Id) &&
            !activeCourseIdsWithRecentModules.Contains(c.Id) &&
            !activeCourseIdsWithRecentMaterials.Contains(c.Id)
        ).ToList();

        if (!coursesToArchive.Any())
        {
            _logger.LogInformation("No inactive courses found that are eligible for archiving.");
            return;
        }

        _logger.LogInformation("Found {Count} inactive courses to archive.", coursesToArchive.Count);

        foreach (var course in coursesToArchive)
        {
            course.Archive();
            unitOfWork.Repository<Course, Guid>().Update(course);
            _logger.LogInformation("Archived course {CourseId} ({CourseName}).", course.Id, course.CourseName);
        }

        await unitOfWork.SaveChangesAsync(cancellationToken);
        _logger.LogInformation("Successfully archived {Count} courses.", coursesToArchive.Count);
    }
}
