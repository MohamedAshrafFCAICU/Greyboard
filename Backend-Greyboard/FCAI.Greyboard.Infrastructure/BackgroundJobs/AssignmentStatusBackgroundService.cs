using FCAI.Greyboard.Domain.Entities.Classwork.Assignment;
using FCAI.Greyboard.Domain.Entities.Classwork.Assignment.Enums;
using FCAI.Greyboard.Domain.Repositories;
using Greyboard.Domain.Entities.CourseManagement.Enums;
using Greyboard.Infrastructure.SharedIntegration.Abstractions;
using Greyboard.Infrastructure.SharedIntegration.Messages;
using Microsoft.Extensions.DependencyInjection;
using Microsoft.Extensions.Hosting;
using Microsoft.Extensions.Logging;

namespace Greyboard.Infrastructure.BackgroundJobs;

public class AssignmentStatusBackgroundService : BackgroundService
{
    private readonly IServiceProvider _serviceProvider;
    private readonly ILogger<AssignmentStatusBackgroundService> _logger;
    private readonly TimeSpan _checkInterval = TimeSpan.FromMinutes(2); 

    public AssignmentStatusBackgroundService(
        IServiceProvider serviceProvider,
        ILogger<AssignmentStatusBackgroundService> logger)
    {
        _serviceProvider = serviceProvider;
        _logger = logger;
    }

    protected override async Task ExecuteAsync(CancellationToken stoppingToken)
    {
        _logger.LogInformation("Assignment Status Background Service started.");

        while (!stoppingToken.IsCancellationRequested)
        {
            try
            {
                await ProcessMissingSubmissionsAsync(stoppingToken);
                await ProcessPlagiarismChecksAsync(stoppingToken);
            }
            catch (Exception ex)
            {
                _logger.LogError(ex, "Error occurred while processing assignments.");
            }

            await Task.Delay(_checkInterval, stoppingToken);
        }

        _logger.LogInformation("Assignment Status Background Service stopped.");
    }

    private async Task ProcessMissingSubmissionsAsync(CancellationToken cancellationToken)
    {
        using var scope = _serviceProvider.CreateScope();
        var unitOfWork = scope.ServiceProvider.GetRequiredService<IUnitOfWork>();
        var enrollmentRepository = scope.ServiceProvider.GetRequiredService<ICourseEnrollmentRepository>();

        _logger.LogInformation("Starting to process missing assignment submissions...");

        var now = DateTime.UtcNow;

        var assignments = await unitOfWork.Repository<Assignment, Guid>()
            .GetAsync(a => !a.IsDeleted, cancellationToken);

        var expiredAssignments = assignments.Where(a =>
        {
            var overallDeadline = a.AllowLateSubmission && a.LatePenaltyDurationDays.HasValue
                ? a.DueDate.AddDays(a.LatePenaltyDurationDays.Value)
                : a.DueDate;

            return now > overallDeadline;
        }).ToList();

        if (!expiredAssignments.Any())
        {
            _logger.LogInformation("No expired assignments found.");
            return;
        }

        _logger.LogInformation("Found {Count} expired assignments.", expiredAssignments.Count);

        var processedCount = 0;

        foreach (var assignment in expiredAssignments)
        {
            try
            {
                var created = await CreateMissingSubmissionsForAssignmentAsync(
                    assignment, 
                    unitOfWork, 
                    enrollmentRepository, 
                    cancellationToken);
                processedCount += created;
            }
            catch (Exception ex)
            {
                _logger.LogError(ex, "Error processing assignment {AssignmentId}", assignment.Id);
            }
        }

        if (processedCount > 0)
        {
            await unitOfWork.SaveChangesAsync(cancellationToken);
            _logger.LogInformation("Created {Count} missing submission records.", processedCount);
        }
        else
        {
            _logger.LogInformation("No missing submissions to create.");
        }
    }

    private async Task<int> CreateMissingSubmissionsForAssignmentAsync(
        Assignment assignment,
        IUnitOfWork unitOfWork,
        ICourseEnrollmentRepository enrollmentRepository,
        CancellationToken cancellationToken)
    {
        var enrollments = await enrollmentRepository.GetAcceptedEnrollmentsAsync(
            assignment.CourseId,
            cancellationToken);

        var studentIds = enrollments
            .Where(e => e.Role == CourseRole.Student)
            .Select(e => e.UserId)
            .ToList();

        if (!studentIds.Any())
            return 0;

        var existingSubmissions = await unitOfWork.Repository<AssignmentSubmission, Guid>()
            .GetAsync(
                s => s.AssignmentId == assignment.Id,
                cancellationToken);

        var studentsWithActiveSubmissions = existingSubmissions
            .Where(s => !s.IsDeleted)
            .Select(s => s.StudentUserId)
            .Distinct()
            .ToHashSet();

        var studentsWithMissingStatus = existingSubmissions
            .Where(s => s.Status == SubmissionStatus.Missing)
            .Select(s => s.StudentUserId)
            .Distinct()
            .ToHashSet();

        var studentsNeedingMissingRecord = studentIds
            .Where(studentId => !studentsWithActiveSubmissions.Contains(studentId) &&
                               !studentsWithMissingStatus.Contains(studentId))
            .ToList();

        if (!studentsNeedingMissingRecord.Any())
            return 0;

        var createdCount = 0;

        foreach (var studentId in studentsNeedingMissingRecord)
        {
            var missingSubmission = AssignmentSubmission.Create(assignment.Id, studentId);
            missingSubmission.MarkAsMissing();

            await unitOfWork.Repository<AssignmentSubmission, Guid>()
                .AddAsync(missingSubmission, cancellationToken);

            createdCount++;
        }

        _logger.LogInformation(
            "Created {Count} missing submissions for assignment {AssignmentId}",
            createdCount,
            assignment.Id);

        return createdCount;
    }

    private async Task ProcessPlagiarismChecksAsync(CancellationToken cancellationToken)
    {
        using var scope = _serviceProvider.CreateScope();
        var unitOfWork = scope.ServiceProvider.GetRequiredService<IUnitOfWork>();
        var enrollmentRepository = scope.ServiceProvider.GetRequiredService<ICourseEnrollmentRepository>();
        var plagiarismProducer = scope.ServiceProvider.GetRequiredService<IProducer<PlagiarismCheckMessage>>();

        _logger.LogInformation("Starting to process plagiarism checks...");

        var now = DateTime.UtcNow;

        var assignments = await unitOfWork.Repository<Assignment, Guid>()
            .GetAsync(
                a => !a.IsDeleted &&
                     a.CheckPlagiarism &&
                     a.PlagiarismCheckStatus == PlagiarismCheckStatus.NotSent,
                cancellationToken,
                a => a.Submissions);

        var assignmentsReadyForCheck = assignments.Where(a =>
        {
            var overallDeadline = a.AllowLateSubmission && a.LatePenaltyDurationDays.HasValue
                ? a.DueDate.AddDays(a.LatePenaltyDurationDays.Value)
                : a.DueDate;

            return now > overallDeadline;
        }).ToList();

        if (!assignmentsReadyForCheck.Any())
        {
            _logger.LogInformation("No assignments ready for plagiarism check.");
            return;
        }

        _logger.LogInformation("Found {Count} assignments ready for plagiarism check.", assignmentsReadyForCheck.Count);

        foreach (var assignment in assignmentsReadyForCheck)
        {
            try
            {
                await SendPlagiarismCheckRequestAsync(
                    assignment,
                    unitOfWork,
                    enrollmentRepository,
                    plagiarismProducer,
                    cancellationToken);
            }
            catch (Exception ex)
            {
                _logger.LogError(ex, "Error sending plagiarism check for assignment {AssignmentId}", assignment.Id);
            }
        }
    }

    private async Task SendPlagiarismCheckRequestAsync(
        Assignment assignment,
        IUnitOfWork unitOfWork,
        ICourseEnrollmentRepository enrollmentRepository,
        IProducer<PlagiarismCheckMessage> plagiarismProducer,
        CancellationToken cancellationToken)
    {
        var submissions = await unitOfWork.Repository<AssignmentSubmission, Guid>()
            .GetAsync(
                s => s.AssignmentId == assignment.Id &&
                     !s.IsDeleted &&
                     s.Status == SubmissionStatus.Submitted,
                cancellationToken,
                s => s.Attachments);

        if (submissions.Count < 2)
        {
            _logger.LogInformation(
                "Assignment {AssignmentId} has less than 2 submissions. Skipping plagiarism check.",
                assignment.Id);
            
            var assignmentForUpdate = await unitOfWork.Repository<Assignment, Guid>()
                .GetByIdForUpdateAsync(assignment.Id, cancellationToken);
            
            if (assignmentForUpdate != null)
            {
                assignmentForUpdate.MarkPlagiarismCheckAsCompleted();
                await unitOfWork.SaveChangesAsync(cancellationToken);
            }
            
            return;
        }

        var enrollments = await enrollmentRepository.GetAcceptedEnrollmentsAsync(
            assignment.CourseId,
            cancellationToken);

        var enrollmentMap = enrollments.ToDictionary(e => e.UserId, e => e.StudentIdInCourse);

        var submissionObjects = new List<SubmissionObject>();

        foreach (var submission in submissions)
        {
            var studentIdInCourse = enrollmentMap.GetValueOrDefault(submission.StudentUserId);

            var submissionPath = $"/uploads/courses/{assignment.CourseId}/assignments/{assignment.Id}/submissions/{submission.Id}";

            var fileExtension = submission.Attachments
                .Where(a => !a.IsDeleted && !string.IsNullOrEmpty(a.File.FileExtension))
                .GroupBy(a => a.File.FileExtension.ToLowerInvariant())
                .OrderByDescending(g => g.Count())
                .Select(g => g.Key)
                .FirstOrDefault() ?? ".txt";

            submissionObjects.Add(new SubmissionObject
            {
                SubmissionId = submission.Id,
                Path = submissionPath,
                StudentIdInCourse = studentIdInCourse,
                FileExtension = fileExtension
            });
        }

        var message = new PlagiarismCheckMessage
        {
            AssignmentId = assignment.Id,
            SubmissionObjects = submissionObjects,
            Options = new PlagiarismCheckOptions
            {
                RiskThreshold = assignment.PlagiarismRiskThreshold ?? 0.00m,
                Language = "en"
            },
            RequestedAt = DateTime.UtcNow
        };

        plagiarismProducer.Send(message);

        var assignmentToUpdate = await unitOfWork.Repository<Assignment, Guid>()
            .GetByIdForUpdateAsync(assignment.Id, cancellationToken);
        
        if (assignmentToUpdate != null)
        {
            assignmentToUpdate.MarkPlagiarismCheckAsPending();
            await unitOfWork.SaveChangesAsync(cancellationToken);
        }

        _logger.LogInformation(
            "Sent plagiarism check request for assignment {AssignmentId} with {Count} submissions",
            assignment.Id,
            submissionObjects.Count);
    }
}
