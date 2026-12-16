using FCAI.Greyboard.Application.Abstraction.SharedKernel.Services;
using Greyboard.Application.Abstractions.Admin.Services;
using Greyboard.Application.Abstractions.UserManagement.Services;
using Greyboard.Application.Abstractions.Calendar.Services;
using Greyboard.Application.Abstractions.Classwork.DTOs;
using Greyboard.Application.Abstractions.Classwork.Services;
using Greyboard.Application.Abstractions.Notifications.Services;
using INotificationService = Greyboard.Application.Abstractions.Notifications.Services.INotificationService;
using NotificationType = Greyboard.Domain.Entities.Notifications.Enums.NotificationType;
using Greyboard.Application.CourseManagement.Helpers;
using Greyboard.Application.SharedKernel.Exceptions;
using Greyboard.Domain.Entities.Notifications;
using Greyboard.Domain.Entities.Notifications.Enums;
using Greyboard.Domain.Entities.CourseManagement.Enums;
using Greyboard.Domain.Entities.Admin.Enums;
using Microsoft.Extensions.Logging;
using FCAI.Greyboard.Domain.Entities.Classwork.Assignment;
using FCAI.Greyboard.Domain.Entities.Classwork.Grade;
using FCAI.Greyboard.Domain.Entities.Classwork.Assignment.Enums;
using FCAI.Greyboard.Domain.Entities.Classwork.Grade.Enums;
using FCAI.Greyboard.Domain.Repositories;

namespace Greyboard.Application.Classwork.Services;

public class AssignmentService : IAssignmentService
{
    private readonly IUnitOfWork _unitOfWork;
    private readonly ICourseEnrollmentRepository _enrollmentRepository;
    private readonly IFileStorageService _fileStorageService;
    private readonly ICourseCalendarService _calendarService;
    private readonly IIdentityService _identityService;
    private readonly IAuditLogger _auditLogger;
    private readonly INotificationService _notificationService;
    private readonly ILogger<AssignmentService> _logger;
    private readonly IGradeRepository _gradeRepository;

    public AssignmentService(
        IUnitOfWork unitOfWork,
        ICourseEnrollmentRepository enrollmentRepository,
        IFileStorageService fileStorageService,
        IIdentityService identityService,
        IAuditLogger auditLogger,
        ILogger<AssignmentService> logger,
        IGradeRepository gradeRepository,
        ICourseCalendarService calendarService,
        INotificationService notificationService)
    {
        _unitOfWork = unitOfWork;
        _enrollmentRepository = enrollmentRepository;
        _fileStorageService = fileStorageService;
        _identityService = identityService;
        _auditLogger = auditLogger;
        _calendarService = calendarService;
        _logger = logger;
        _gradeRepository = gradeRepository;
        _notificationService = notificationService;
    }

    private async Task<string> GetUserNameAsync(Guid userId, CancellationToken cancellationToken)
    {
        try
        {
            var profile = await _identityService.GetUserProfileAsync(userId, cancellationToken);
            return $"{profile.FirstName} {profile.LastName}".Trim();
        }
        catch
        {
            return "Unknown User";
        }
    }

    public async Task<AssignmentDetailResponse> CreateAssignmentAsync(
        Guid courseId, Guid userId, CreateAssignmentRequest request,
        List<(Stream Stream, string FileName, string? ContentType)> attachments,
        CancellationToken cancellationToken = default)
    {
        var course = await CourseHelper.GetCourseOrThrowAsync(_unitOfWork, courseId, cancellationToken);
        var enrollment = await CourseHelper.GetEnrollmentIfNotCreatorAsync(_enrollmentRepository, course, userId, cancellationToken);
        CourseHelper.EnsureInstructorAccess(course, userId, enrollment);

        var assignment = Assignment.Create(
            courseId,
            userId,
            request.Title,
            request.DueDate,
            request.Instructions,
            request.AllowLateSubmission,
            request.AllowLateSubmission ? request.LatePenaltyPercentagePerDay : null,
            request.AllowLateSubmission ? request.LatePenaltyDurationDays : null,
            request.IsAutoGraded,
            request.CheckPlagiarism,
            request.CheckPlagiarism ? request.PlagiarismRiskThreshold : null);

        await _unitOfWork.Repository<Assignment, Guid>().AddAsync(assignment, cancellationToken);

        await UploadAndCreateAttachmentsAsync(assignment.Id, courseId, attachments, cancellationToken);

        var maxOrderIndex = await _gradeRepository.GetMaxOrderIndexAsync(courseId, cancellationToken);

        var gradeItem = GradeItem.Create(
            courseId,
            request.Title,
            request.MaxPoints,
            GradeItemType.Assignment,
            false,
            maxOrderIndex + 1,
            assignmentId: assignment.Id);
        
        await _unitOfWork.Repository<GradeItem, Guid>().AddAsync(gradeItem, cancellationToken);

        await _unitOfWork.SaveChangesAsync(cancellationToken);

        var userName = await GetUserNameAsync(userId, cancellationToken);
        await _auditLogger.RecordAuditLogAsync(userId, userName, AuditAction.Create, AuditEntityType.Assignment,
            assignment.Id.ToString(), $"Created assignment '{assignment.Title}' in course '{course.CourseName}'", cancellationToken: cancellationToken);

        await _calendarService.SyncAssignmentEventAsync(courseId, userId, assignment.Id, assignment.Title, assignment.DueDate, cancellationToken);

        var (notifTitle, notifMessage) = NotificationMessages.NewAssignment(assignment.Title, course.CourseName);
        await _notificationService.CreateNotificationsForAcceptedStudentsAsync(
            courseId,
            NotificationType.NewAssignment,
            notifTitle,
            notifMessage,
            assignment.Id,
            cancellationToken);

        return await GetAssignmentDetailAsync(assignment.Id, courseId, cancellationToken);
    }

    public async Task<AssignmentDetailResponse> UpdateAssignmentAsync(
        Guid courseId, Guid assignmentId, Guid userId, UpdateAssignmentRequest request,
        List<(Stream Stream, string FileName, string? ContentType)>? newAttachments,
        CancellationToken cancellationToken = default)
    {
        var course = await CourseHelper.GetCourseOrThrowAsync(_unitOfWork, courseId, cancellationToken);
        var enrollment = await CourseHelper.GetEnrollmentIfNotCreatorAsync(_enrollmentRepository, course, userId, cancellationToken);
        CourseHelper.EnsureInstructorAccess(course, userId, enrollment);

        var assignment = await GetAssignmentForUpdateOrThrowAsync(assignmentId, courseId, cancellationToken);

        assignment.UpdateDetails(
            request.Title,
            request.DueDate,
            request.Instructions,
            request.AllowLateSubmission,
            request.AllowLateSubmission ? request.LatePenaltyPercentagePerDay : null,
            request.AllowLateSubmission ? request.LatePenaltyDurationDays : null,
            request.IsAutoGraded,
            request.CheckPlagiarism,
            request.CheckPlagiarism ? request.PlagiarismRiskThreshold : null);

        if (request.RemoveAttachmentIds is { Count: > 0 })
        {
            await RemoveAttachmentsAsync(assignmentId, request.RemoveAttachmentIds, userId, cancellationToken);
        }

        if (newAttachments is { Count: > 0 })
        {
            await UploadAndCreateAttachmentsAsync(assignmentId, courseId, newAttachments, cancellationToken);
        }

        var gradeItem = await _unitOfWork.Repository<GradeItem, Guid>()
            .GetFirstOrDefaultAsync(g => g.AssignmentId == assignmentId, cancellationToken);
        if (gradeItem is not null)
        {
            var gradeItemForUpdate = await _unitOfWork.Repository<GradeItem, Guid>()
                .GetByIdForUpdateAsync(gradeItem.Id, cancellationToken);
            gradeItemForUpdate?.UpdateDetails(request.Title, request.MaxPoints);
        }

        await _unitOfWork.SaveChangesAsync(cancellationToken);

        var userName = await GetUserNameAsync(userId, cancellationToken);
        await _auditLogger.RecordAuditLogAsync(userId, userName, AuditAction.Update, AuditEntityType.Assignment,
            assignment.Id.ToString(), $"Updated assignment '{assignment.Title}' in course '{course.CourseName}'", cancellationToken: cancellationToken);

        await _calendarService.SyncAssignmentEventAsync(courseId, userId, assignment.Id, assignment.Title, assignment.DueDate, cancellationToken);

        return await GetAssignmentDetailAsync(assignmentId, courseId, cancellationToken);
    }

    public async Task DeleteAssignmentAsync(Guid courseId, Guid assignmentId, Guid userId, CancellationToken cancellationToken = default)
    {
        var course = await CourseHelper.GetCourseOrThrowAsync(_unitOfWork, courseId, cancellationToken);
        var enrollment = await CourseHelper.GetEnrollmentIfNotCreatorAsync(_enrollmentRepository, course, userId, cancellationToken);
        CourseHelper.EnsureInstructorAccess(course, userId, enrollment);

        var assignment = await GetAssignmentForUpdateOrThrowAsync(assignmentId, courseId, cancellationToken);

        assignment.MarkAsDeleted(userId.ToString());

        var gradeItem = await _unitOfWork.Repository<GradeItem, Guid>()
            .GetFirstOrDefaultAsync(g => g.AssignmentId == assignmentId, cancellationToken);
        if (gradeItem is not null)
        {
            var gradeItemForUpdate = await _unitOfWork.Repository<GradeItem, Guid>()
                .GetByIdForUpdateAsync(gradeItem.Id, cancellationToken);
            gradeItemForUpdate?.MarkAsDeleted(userId.ToString());
        }

        await _unitOfWork.SaveChangesAsync(cancellationToken);

        var userName = await GetUserNameAsync(userId, cancellationToken);
        await _auditLogger.RecordAuditLogAsync(userId, userName, AuditAction.Delete, AuditEntityType.Assignment,
            assignmentId.ToString(), $"Deleted assignment '{assignment.Title}' in course '{course.CourseName}'", cancellationToken: cancellationToken);

        await _calendarService.RemoveLinkedEventAsync(courseId, assignmentId, cancellationToken);
    }

    public async Task<List<AssignmentListItemResponse>> GetAllAssignmentsAsync(Guid courseId, Guid userId, CancellationToken cancellationToken = default)
    {
        var course = await CourseHelper.GetCourseOrThrowAsync(_unitOfWork, courseId, cancellationToken);
        var enrollment = await CourseHelper.GetEnrollmentIfNotCreatorAsync(_enrollmentRepository, course, userId, cancellationToken);
        CourseHelper.EnsureEnrolledAccess(course, userId, enrollment);

        var assignments = await _unitOfWork.Repository<Assignment, Guid>()
            .GetAsync(
                a => a.CourseId == courseId,
                cancellationToken,
                a => a.Attachments,
                a => a.Submissions);

        var gradeItems = await _unitOfWork.Repository<GradeItem, Guid>()
            .GetAsync(gi => gi.CourseId == courseId && gi.AssignmentId != null && !gi.IsDeleted, cancellationToken);
        var gradeItemMap = gradeItems.ToDictionary(gi => gi.AssignmentId!.Value, gi => gi);

        return assignments
            .Where(a => !a.IsDeleted)
            .OrderByDescending(a => a.CreatedOn)
            .Select(a =>
            {
                gradeItemMap.TryGetValue(a.Id, out var gi);
                return new AssignmentListItemResponse
                {
                    Id = a.Id,
                    Title = a.Title,
                    MaxPoints = gi?.TotalPoints ?? 0,
                    DueDate = a.DueDate,
                    Status = a.Status.ToString(),
                    AllowLateSubmission = a.AllowLateSubmission,
                    CheckPlagiarism = a.CheckPlagiarism,
                    IsAutoGraded = a.IsAutoGraded,
                    IsPublished = gi?.IsPublished ?? false,
                    AttachmentCount = a.Attachments?.Count(att => !att.IsDeleted) ?? 0,
                    SubmissionCount = a.Submissions?.Count(s => !s.IsDeleted) ?? 0,
                    CreatedOn = a.CreatedOn
                };
            })
            .ToList();
    }

    public async Task<AssignmentDetailResponse> GetAssignmentByIdAsync(Guid courseId, Guid assignmentId, Guid userId, CancellationToken cancellationToken = default)
    {
        var course = await CourseHelper.GetCourseOrThrowAsync(_unitOfWork, courseId, cancellationToken);
        var enrollment = await CourseHelper.GetEnrollmentIfNotCreatorAsync(_enrollmentRepository, course, userId, cancellationToken);
        CourseHelper.EnsureEnrolledAccess(course, userId, enrollment);

        return await GetAssignmentDetailAsync(assignmentId, courseId, cancellationToken);
    }

    public async Task<FileDownloadResult> DownloadAttachmentAsync(Guid courseId, Guid assignmentId, Guid attachmentId, Guid userId, CancellationToken cancellationToken = default)
    {
        var course = await CourseHelper.GetCourseOrThrowAsync(_unitOfWork, courseId, cancellationToken);
        var enrollment = await CourseHelper.GetEnrollmentIfNotCreatorAsync(_enrollmentRepository, course, userId, cancellationToken);
        CourseHelper.EnsureEnrolledAccess(course, userId, enrollment);

        await GetAssignmentOrThrowAsync(assignmentId, courseId, cancellationToken);

        var attachment = await _unitOfWork.Repository<AssignmentAttachment, Guid>().GetByIdAsync(attachmentId, cancellationToken);

        if (attachment is null || attachment.AssignmentId != assignmentId || attachment.IsDeleted)
            throw NotFoundException.ForEntity<AssignmentAttachment>(attachmentId);

        var downloadResult = await _fileStorageService.DownloadFileAsync(attachment.File.FilePath, cancellationToken);

        if (downloadResult is null)
        {
            _logger.LogError("File not found on storage for attachment {AttachmentId}, path: {FilePath}", attachmentId, attachment.File.FilePath);
            throw new NotFoundException("The requested file could not be found on the server.");
        }

        downloadResult.FileName = attachment.File.FileName;

        return downloadResult;
    }

    public async Task<SubmissionResponse> SubmitAssignmentAsync(
        Guid courseId, Guid assignmentId, Guid userId,
        List<(Stream Stream, string FileName, string? ContentType)> files,
        CancellationToken cancellationToken = default)
    {
        var course = await CourseHelper.GetCourseOrThrowAsync(_unitOfWork, courseId, cancellationToken);
        var enrollment = await CourseHelper.GetEnrollmentIfNotCreatorAsync(_enrollmentRepository, course, userId, cancellationToken);
        CourseHelper.EnsureEnrolledAccess(course, userId, enrollment);
        EnsureStudentRole(course, userId, enrollment);

        var assignment = await GetAssignmentOrThrowAsync(assignmentId, courseId, cancellationToken);

        var existingSubmissions = await _unitOfWork.Repository<AssignmentSubmission, Guid>()
            .GetAsync(
                s => s.AssignmentId == assignmentId && s.StudentUserId == userId,
                cancellationToken);

        var activeSubmission = existingSubmissions.FirstOrDefault(s => !s.IsDeleted);
        
        if (activeSubmission is not null)
            throw new BusinessRuleException("DuplicateSubmission", "You have already submitted this assignment. Delete your existing submission first to re-submit.");

        ValidateSubmissionTiming(assignment);

        var submission = AssignmentSubmission.Create(assignmentId, userId);
        submission.Submit(assignment.DueDate, assignment.AllowLateSubmission, assignment.LatePenaltyDurationDays);

        await _unitOfWork.Repository<AssignmentSubmission, Guid>().AddAsync(submission, cancellationToken);

        await UploadAndCreateSubmissionAttachmentsAsync(submission.Id, courseId, assignmentId, files, cancellationToken);

        var gradeItem = await _unitOfWork.Repository<GradeItem, Guid>()
            .GetFirstOrDefaultAsync(gi => gi.AssignmentId == assignmentId, cancellationToken);

        if (gradeItem is not null)
        {
            var existingGrade = await _unitOfWork.Repository<Grade, Guid>()
                .GetFirstOrDefaultWithDeletedAsync(g => g.GradeItemId == gradeItem.Id && g.StudentUserId == userId, cancellationToken);

            if (existingGrade is not null)
            {
                existingGrade.RestoreAsPending();
            }
            else
            {
                var grade = Grade.Create(gradeItem.Id, userId, 0, GradingStatus.Pending);
                await _unitOfWork.Repository<Grade, Guid>().AddAsync(grade, cancellationToken);
            }
        }

        await _unitOfWork.SaveChangesAsync(cancellationToken);

        var userName = await GetUserNameAsync(userId, cancellationToken);
        await _auditLogger.RecordAuditLogAsync(userId, userName, AuditAction.Create, AuditEntityType.Assignment,
            submission.Id.ToString(), $"Submitted assignment '{assignment.Title}' in course '{course.CourseName}'", cancellationToken: cancellationToken);

        return await GetSubmissionDetailAsync(submission.Id, cancellationToken);
    }

    public async Task<SubmissionResponse?> GetStudentSubmissionAsync(Guid courseId, Guid assignmentId, Guid userId, CancellationToken cancellationToken = default)
    {
        var course = await CourseHelper.GetCourseOrThrowAsync(_unitOfWork, courseId, cancellationToken);
        var enrollment = await CourseHelper.GetEnrollmentIfNotCreatorAsync(_enrollmentRepository, course, userId, cancellationToken);
        CourseHelper.EnsureEnrolledAccess(course, userId, enrollment);
        EnsureStudentRole(course, userId, enrollment);

        await GetAssignmentOrThrowAsync(assignmentId, courseId, cancellationToken);

        var submissions = await _unitOfWork.Repository<AssignmentSubmission, Guid>()
            .GetAsync(
                s => s.AssignmentId == assignmentId && s.StudentUserId == userId,
                cancellationToken,
                s => s.Attachments);

        var activeSubmission = submissions.FirstOrDefault(s => !s.IsDeleted);

        if (activeSubmission is null)
            return null;

        var response = MapSubmissionResponse(activeSubmission);

        var gradeItem = await _unitOfWork.Repository<GradeItem, Guid>()
            .GetFirstOrDefaultAsync(gi => gi.AssignmentId == assignmentId && !gi.IsDeleted, cancellationToken);

        if (gradeItem is not null && gradeItem.IsPublished)
        {
            var grade = await _unitOfWork.Repository<Grade, Guid>()
                .GetFirstOrDefaultAsync(g => g.GradeItemId == gradeItem.Id && g.StudentUserId == userId && !g.IsDeleted, cancellationToken);

            if (grade is not null)
            {
                response.Grade = grade.Score;
                response.GradingStatus = grade.GradingStatus.ToString();
                response.GradedAt = grade.GradedAt;
            }
        }

        return response;
    }

    public async Task DeleteSubmissionAsync(Guid courseId, Guid assignmentId, Guid userId, CancellationToken cancellationToken = default)
    {
        var course = await CourseHelper.GetCourseOrThrowAsync(_unitOfWork, courseId, cancellationToken);
        var enrollment = await CourseHelper.GetEnrollmentIfNotCreatorAsync(_enrollmentRepository, course, userId, cancellationToken);
        CourseHelper.EnsureEnrolledAccess(course, userId, enrollment);
        EnsureStudentRole(course, userId, enrollment);

        var assignment = await GetAssignmentOrThrowAsync(assignmentId, courseId, cancellationToken);

        var submissions = await _unitOfWork.Repository<AssignmentSubmission, Guid>()
            .GetAsync(
                s => s.AssignmentId == assignmentId && s.StudentUserId == userId,
                cancellationToken);

        var activeSubmission = submissions.FirstOrDefault(s => !s.IsDeleted);

        if (activeSubmission is null)
            throw new NotFoundException("You do not have a submission for this assignment.");

        var gradeItem = await _unitOfWork.Repository<GradeItem, Guid>()
            .GetFirstOrDefaultAsync(gi => gi.AssignmentId == assignmentId, cancellationToken);

        if (gradeItem is not null)
        {
            var grade = await _unitOfWork.Repository<Grade, Guid>()
                .GetFirstOrDefaultAsync(g => g.GradeItemId == gradeItem.Id && g.StudentUserId == userId && !g.IsDeleted, cancellationToken);

            if (grade is not null && grade.GradingStatus == GradingStatus.Graded)
                throw new BusinessRuleException("SubmissionGraded", "Cannot delete a submission that has already been graded.");

            if (grade is not null)
            {
                var gradeForUpdate = await _unitOfWork.Repository<Grade, Guid>()
                    .GetByIdForUpdateAsync(grade.Id, cancellationToken);
                gradeForUpdate?.MarkAsDeleted(userId.ToString());
            }
        }

        ValidateDeletionTiming(assignment);

        var submissionForUpdate = await _unitOfWork.Repository<AssignmentSubmission, Guid>()
            .GetByIdForUpdateAsync(activeSubmission.Id, cancellationToken);

        submissionForUpdate!.MarkAsDeleted(userId.ToString());

        await _unitOfWork.SaveChangesAsync(cancellationToken);

        var userName = await GetUserNameAsync(userId, cancellationToken);
        await _auditLogger.RecordAuditLogAsync(userId, userName, AuditAction.Delete, AuditEntityType.Assignment,
            activeSubmission.Id.ToString(), $"Deleted submission for assignment '{assignment.Title}' in course '{course.CourseName}'", cancellationToken: cancellationToken);
    }

    public async Task<List<AssignmentSubmissionListItemResponse>> GetAssignmentSubmissionsAsync(
        Guid courseId, Guid assignmentId, Guid userId, CancellationToken cancellationToken = default)
    {
        var course = await CourseHelper.GetCourseOrThrowAsync(_unitOfWork, courseId, cancellationToken);
        var enrollment = await CourseHelper.GetEnrollmentIfNotCreatorAsync(_enrollmentRepository, course, userId, cancellationToken);
        CourseHelper.EnsureInstructorAccess(course, userId, enrollment);

        await GetAssignmentOrThrowAsync(assignmentId, courseId, cancellationToken);

        var enrollments = await _enrollmentRepository.GetAcceptedEnrollmentsAsync(courseId, cancellationToken);
        var studentMap = enrollments
            .Where(e => e.Role == CourseRole.Student)
            .ToDictionary(e => e.UserId, e => e);

        var submissions = await _unitOfWork.Repository<AssignmentSubmission, Guid>()
            .GetAsync(
                s => s.AssignmentId == assignmentId && !s.IsDeleted && s.Status == SubmissionStatus.Submitted,
                cancellationToken,
                s => s.PlagiarismReport!);

        var gradeItem = await _unitOfWork.Repository<GradeItem, Guid>()
            .GetFirstOrDefaultAsync(gi => gi.AssignmentId == assignmentId, cancellationToken);

        List<Grade> grades = [];
        if (gradeItem is not null)
        {
            grades = [.. await _unitOfWork.Repository<Grade, Guid>()
                .GetAsync(g => g.GradeItemId == gradeItem.Id && !g.IsDeleted, cancellationToken)];
        }

        var result = new List<AssignmentSubmissionListItemResponse>();

        foreach (var submission in submissions)
        {
            if (studentMap.TryGetValue(submission.StudentUserId, out var student))
            {
                var studentGrade = grades.FirstOrDefault(g => g.StudentUserId == submission.StudentUserId);

                result.Add(new AssignmentSubmissionListItemResponse
                {
                    SubmissionId = submission.Id,
                    StudentUserId = submission.StudentUserId,
                    StudentName = $"{student.FirstName} {student.LastName}",
                    StudentIdInCourse = course.IdGenType == StudentIdGenerationType.Manual ? student.StudentIdInCourse : null,
                    SubmissionDate = submission.CreatedOn,
                    IsCheated = submission.PlagiarismReport?.IsCheated ?? false,
                    Grade = studentGrade?.Score,
                    GradingStatus = studentGrade?.GradingStatus.ToString()
                });
            }
        }

        return result;
    }

    public async Task<InstructorSubmissionDetailResponse> GetSubmissionDetailsForInstructorAsync(
        Guid courseId, Guid assignmentId, Guid submissionId, Guid userId, CancellationToken cancellationToken = default)
    {
        var course = await CourseHelper.GetCourseOrThrowAsync(_unitOfWork, courseId, cancellationToken);
        var enrollment = await CourseHelper.GetEnrollmentIfNotCreatorAsync(_enrollmentRepository, course, userId, cancellationToken);
        CourseHelper.EnsureInstructorAccess(course, userId, enrollment);

        await GetAssignmentOrThrowAsync(assignmentId, courseId, cancellationToken);

        var submission = await _unitOfWork.Repository<AssignmentSubmission, Guid>()
            .GetByIdAsync(submissionId, false, cancellationToken, s => s.Attachments, s => s.PlagiarismReport!);

        if (submission is null || submission.AssignmentId != assignmentId || submission.IsDeleted)
            throw NotFoundException.ForEntity<AssignmentSubmission>(submissionId);

        var enrollments = await _enrollmentRepository.GetAcceptedEnrollmentsAsync(courseId, cancellationToken);
        var student = enrollments.FirstOrDefault(e => e.UserId == submission.StudentUserId);

        var gradeItem = await _unitOfWork.Repository<GradeItem, Guid>()
            .GetFirstOrDefaultAsync(gi => gi.AssignmentId == assignmentId, cancellationToken);

        Grade? grade = null;
        if (gradeItem is not null)
        {
            grade = await _unitOfWork.Repository<Grade, Guid>()
                .GetFirstOrDefaultAsync(g => g.GradeItemId == gradeItem.Id && g.StudentUserId == submission.StudentUserId && !g.IsDeleted, cancellationToken);
        }

        return new InstructorSubmissionDetailResponse
        {
            SubmissionId = submission.Id,
            StudentUserId = submission.StudentUserId,
            StudentName = student != null ? $"{student.FirstName} {student.LastName}" : "Unknown Student",
            StudentIdInCourse = (student != null && course.IdGenType == StudentIdGenerationType.Manual) ? student.StudentIdInCourse : null,
            Status = submission.Status.ToString(),
            IsLate = submission.IsLate,
            LateDurationMinutes = submission.LateDurationMinutes,
            Grade = grade?.Score,
            GradingStatus = grade?.GradingStatus.ToString(),
            GradedAt = grade?.GradedAt,
            SubmissionDate = submission.CreatedOn,
            Attachments = submission.Attachments?
                .Where(a => !a.IsDeleted)
                .Select(SubmissionAttachmentResponse.FromEntity)
                .ToList() ?? [],
            IsCheated = submission.PlagiarismReport?.IsCheated ?? false
        };
    }

    public async Task<FileDownloadResult> DownloadSubmissionAttachmentAsync(
        Guid courseId, Guid assignmentId, Guid submissionId, Guid attachmentId, Guid userId, CancellationToken cancellationToken = default)
    {
        var course = await CourseHelper.GetCourseOrThrowAsync(_unitOfWork, courseId, cancellationToken);
        var enrollment = await CourseHelper.GetEnrollmentIfNotCreatorAsync(_enrollmentRepository, course, userId, cancellationToken);
        CourseHelper.EnsureInstructorAccess(course, userId, enrollment);

        await GetAssignmentOrThrowAsync(assignmentId, courseId, cancellationToken);

        var submission = await _unitOfWork.Repository<AssignmentSubmission, Guid>().GetByIdAsync(submissionId, cancellationToken);
        if (submission is null || submission.AssignmentId != assignmentId || submission.IsDeleted)
            throw NotFoundException.ForEntity<AssignmentSubmission>(submissionId);

        var attachment = await _unitOfWork.Repository<AssignmentSubmissionAttachment, Guid>().GetByIdAsync(attachmentId, cancellationToken);

        if (attachment is null || attachment.AssignmentSubmissionId != submissionId || attachment.IsDeleted)
            throw NotFoundException.ForEntity<AssignmentSubmissionAttachment>(attachmentId);

        var downloadResult = await _fileStorageService.DownloadFileAsync(attachment.File.FilePath, cancellationToken);

        if (downloadResult is null)
        {
            _logger.LogError("File not found on storage for submission attachment {AttachmentId}, path: {FilePath}", attachmentId, attachment.File.FilePath);
            throw new NotFoundException("The requested file could not be found on the server.");
        }

        downloadResult.FileName = attachment.File.FileName;

        return downloadResult;
    }

    public async Task<PlagiarismReportResponse> GetPlagiarismReportAsync(
        Guid courseId, Guid assignmentId, Guid submissionId, Guid userId, CancellationToken cancellationToken = default)
    {
        var course = await CourseHelper.GetCourseOrThrowAsync(_unitOfWork, courseId, cancellationToken);
        var enrollment = await CourseHelper.GetEnrollmentIfNotCreatorAsync(_enrollmentRepository, course, userId, cancellationToken);
        CourseHelper.EnsureInstructorAccess(course, userId, enrollment);

        await GetAssignmentOrThrowAsync(assignmentId, courseId, cancellationToken);

        var submission = await _unitOfWork.Repository<AssignmentSubmission, Guid>()
            .GetByIdAsync(submissionId, false, cancellationToken, s => s.PlagiarismReport!);

        if (submission is null || submission.AssignmentId != assignmentId || submission.IsDeleted)
            throw NotFoundException.ForEntity<AssignmentSubmission>(submissionId);

        var report = submission.PlagiarismReport;
        if (report is null || report.IsDeleted)
            throw new NotFoundException("Plagiarism report was not found for this submission.");

        return new PlagiarismReportResponse
        {
            Id = report.Id,
            AssignmentSubmissionId = report.AssignmentSubmissionId,
            Confidence = report.Confidence,
            Category = report.Category,
            RiskScore = report.RiskScore,
            ReportJson = report.ReportJson,
            IsCheated = report.IsCheated
        };
    }

    public async Task UpdatePlagiarismStatusAsync(
        Guid courseId, Guid assignmentId, Guid submissionId, Guid userId, UpdatePlagiarismStatusRequest request, CancellationToken cancellationToken = default)
    {
        var course = await CourseHelper.GetCourseOrThrowAsync(_unitOfWork, courseId, cancellationToken);
        var enrollment = await CourseHelper.GetEnrollmentIfNotCreatorAsync(_enrollmentRepository, course, userId, cancellationToken);
        CourseHelper.EnsureInstructorAccess(course, userId, enrollment);

        await GetAssignmentOrThrowAsync(assignmentId, courseId, cancellationToken);

        var submission = await _unitOfWork.Repository<AssignmentSubmission, Guid>()
            .GetByIdAsync(submissionId, cancellationToken);

        if (submission is null || submission.AssignmentId != assignmentId || submission.IsDeleted)
            throw NotFoundException.ForEntity<AssignmentSubmission>(submissionId);

        var report = await _unitOfWork.Repository<PlagiarismReport, Guid>()
            .GetFirstOrDefaultAsync(r => r.AssignmentSubmissionId == submissionId && !r.IsDeleted, cancellationToken);

        if (report is null)
            throw new NotFoundException("Plagiarism report was not found for this submission.");

        var reportForUpdate = await _unitOfWork.Repository<PlagiarismReport, Guid>()
            .GetByIdForUpdateAsync(report.Id, cancellationToken);

        if (reportForUpdate is null)
            throw new NotFoundException("Plagiarism report was not found for this submission.");

        if (request.IsCheated)
        {
            reportForUpdate.MarkAsCheated();
        }
        else
        {
            reportForUpdate.MarkAsNotCheated();
        }

        await _unitOfWork.SaveChangesAsync(cancellationToken);

        var userName = await GetUserNameAsync(userId, cancellationToken);
        var statusDesc = request.IsCheated ? "cheated" : "not cheated";
        await _auditLogger.RecordAuditLogAsync(userId, userName, AuditAction.Update, AuditEntityType.Assignment,
            submissionId.ToString(), $"Updated plagiarism status for submission '{submissionId}' to {statusDesc} in course '{course.CourseName}'", cancellationToken: cancellationToken);
    }

    #region Private Helpers

    private async Task<Assignment> GetAssignmentOrThrowAsync(Guid assignmentId, Guid courseId, CancellationToken cancellationToken)
    {
        var assignment = await _unitOfWork.Repository<Assignment, Guid>().GetByIdAsync(assignmentId, cancellationToken);

        if (assignment is null || assignment.CourseId != courseId)
            throw NotFoundException.ForEntity<Assignment>(assignmentId);

        if (assignment.IsDeleted)
            throw new BusinessRuleException("AssignmentDeleted", "This assignment has been deleted.");

        return assignment;
    }

    private async Task<Assignment> GetAssignmentForUpdateOrThrowAsync(Guid assignmentId, Guid courseId, CancellationToken cancellationToken)
    {
        var assignment = await _unitOfWork.Repository<Assignment, Guid>().GetByIdForUpdateAsync(assignmentId, cancellationToken);

        if (assignment is null || assignment.CourseId != courseId)
            throw NotFoundException.ForEntity<Assignment>(assignmentId);

        if (assignment.IsDeleted)
            throw new BusinessRuleException("AssignmentDeleted", "This assignment has been deleted.");

        return assignment;
    }

    private async Task<AssignmentDetailResponse> GetAssignmentDetailAsync(Guid assignmentId, Guid courseId, CancellationToken cancellationToken)
    {
        var assignment = await _unitOfWork.Repository<Assignment, Guid>()
            .GetByIdAsync(assignmentId, false, cancellationToken, a => a.Attachments, a => a.Submissions);

        if (assignment is null || assignment.CourseId != courseId)
            throw NotFoundException.ForEntity<Assignment>(assignmentId);

        var gradeItem = await _unitOfWork.Repository<GradeItem, Guid>()
            .GetFirstOrDefaultAsync(gi => gi.AssignmentId == assignmentId && !gi.IsDeleted, cancellationToken);

        var response = new AssignmentDetailResponse
        {
            Id = assignment.Id,
            Title = assignment.Title,
            Instructions = assignment.Instructions,
            MaxPoints = gradeItem?.TotalPoints ?? 0,
            DueDate = assignment.DueDate,
            Status = assignment.Status.ToString(),
            AllowLateSubmission = assignment.AllowLateSubmission,
            LatePenaltyPercentagePerDay = assignment.LatePenaltyPercentagePerDay,
            LatePenaltyDurationDays = assignment.LatePenaltyDurationDays,
            CheckPlagiarism = assignment.CheckPlagiarism,
            PlagiarismRiskThreshold = assignment.PlagiarismRiskThreshold,
            IsAutoGraded = assignment.IsAutoGraded,
            IsPublished = gradeItem?.IsPublished ?? false,
            SubmissionCount = assignment.Submissions?.Count(s => !s.IsDeleted) ?? 0,
            Attachments = assignment.Attachments?
                .Where(a => !a.IsDeleted)
                .Select(AssignmentAttachmentResponse.FromEntity)
                .ToList() ?? [],
            CreatedOn = assignment.CreatedOn
        };
        
        return response;
    }

    private static SubmissionResponse MapSubmissionResponse(AssignmentSubmission submission)
    {
        return new SubmissionResponse
        {
            Id = submission.Id,
            AssignmentId = submission.AssignmentId,
            StudentUserId = submission.StudentUserId,
            Status = submission.Status.ToString(),
            IsLate = submission.IsLate,
            LateDurationMinutes = submission.LateDurationMinutes,
            Attachments = submission.Attachments?
                .Where(a => !a.IsDeleted)
                .Select(SubmissionAttachmentResponse.FromEntity)
                .ToList() ?? [],
            CreatedOn = submission.CreatedOn
        };
    }

    private async Task<SubmissionResponse> GetSubmissionDetailAsync(Guid submissionId, CancellationToken cancellationToken)
    {
        var submission = await _unitOfWork.Repository<AssignmentSubmission, Guid>()
            .GetByIdAsync(submissionId, false, cancellationToken, s => s.Attachments);

        if (submission is null)
            throw NotFoundException.ForEntity<AssignmentSubmission>(submissionId);

        var response = MapSubmissionResponse(submission);

        var gradeItem = await _unitOfWork.Repository<GradeItem, Guid>()
            .GetFirstOrDefaultAsync(gi => gi.AssignmentId == submission.AssignmentId, cancellationToken);

        if (gradeItem is not null)
        {
            var grade = await _unitOfWork.Repository<Grade, Guid>()
                .GetFirstOrDefaultAsync(g => g.GradeItemId == gradeItem.Id && g.StudentUserId == submission.StudentUserId && !g.IsDeleted, cancellationToken);

            if (grade is not null)
            {
                response.Grade = grade.Score;
                response.GradingStatus = grade.GradingStatus.ToString();
                response.GradedAt = grade.GradedAt;
            }
        }

        return response;
    }

    private async Task UploadAndCreateAttachmentsAsync(
        Guid assignmentId, Guid courseId,
        List<(Stream Stream, string FileName, string? ContentType)> files,
        CancellationToken cancellationToken)
    {
        foreach (var file in files)
        {
            var storageResult = await _fileStorageService.SaveFileAsync(
                file.Stream,
                file.FileName,
                $"courses/{courseId}/assignments/{assignmentId}/attachments",
                new FileStorageOptions { ContentType = file.ContentType, GenerateUniqueName = true },
                cancellationToken);

            if (!storageResult.Success)
            {
                _logger.LogError("Failed to upload attachment {FileName} for assignment {AssignmentId}: {Error}",
                    file.FileName, assignmentId, storageResult.ErrorMessage);
                throw new BusinessRuleException("FileUploadFailed", $"Failed to upload file '{file.FileName}'. Please try again.");
            }

            var attachment = AssignmentAttachment.Create(
                assignmentId,
                file.FileName,
                Path.GetExtension(file.FileName),
                storageResult.Size,
                storageResult.FilePath ?? storageResult.Url ?? string.Empty);

            await _unitOfWork.Repository<AssignmentAttachment, Guid>().AddAsync(attachment, cancellationToken);
        }
    }

    private async Task UploadAndCreateSubmissionAttachmentsAsync(
        Guid submissionId, Guid courseId, Guid assignmentId,
        List<(Stream Stream, string FileName, string? ContentType)> files,
        CancellationToken cancellationToken)
    {
        foreach (var file in files)
        {
            var storageResult = await _fileStorageService.SaveFileAsync(
                file.Stream,
                file.FileName,
                $"courses/{courseId}/assignments/{assignmentId}/submissions/{submissionId}",
                new FileStorageOptions { ContentType = file.ContentType, GenerateUniqueName = true },
                cancellationToken);

            if (!storageResult.Success)
            {
                _logger.LogError("Failed to upload submission file {FileName} for submission {SubmissionId}: {Error}",
                    file.FileName, submissionId, storageResult.ErrorMessage);
                throw new BusinessRuleException("FileUploadFailed", $"Failed to upload file '{file.FileName}'. Please try again.");
            }

            var attachment = AssignmentSubmissionAttachment.Create(
                submissionId,
                file.FileName,
                Path.GetExtension(file.FileName),
                storageResult.Size,
                storageResult.FilePath ?? storageResult.Url ?? string.Empty);

            await _unitOfWork.Repository<AssignmentSubmissionAttachment, Guid>().AddAsync(attachment, cancellationToken);
        }
    }

    private async Task RemoveAttachmentsAsync(Guid assignmentId, List<Guid> attachmentIds, Guid userId, CancellationToken cancellationToken)
    {
        foreach (var attachmentId in attachmentIds)
        {
            var attachment = await _unitOfWork.Repository<AssignmentAttachment, Guid>()
                .GetByIdForUpdateAsync(attachmentId, cancellationToken);

            if (attachment is null || attachment.AssignmentId != assignmentId)
                throw NotFoundException.ForEntity<AssignmentAttachment>(attachmentId);

            if (attachment.IsDeleted)
                continue;

            attachment.MarkAsDeleted(userId.ToString());
        }
    }

    private static void EnsureStudentRole(Domain.Entities.CourseManagement.Course course, Guid userId, Domain.Entities.CourseManagement.CourseEnrollment? enrollment)
    {
        if (course.CreatorId == userId)
            throw new ForbiddenException("Course creators cannot submit assignments.");

        if (enrollment is null || enrollment.EnrollmentStatus != EnrollmentStatus.Accepted)
            throw new ForbiddenException("You must be enrolled in this course to submit assignments.");

        if (enrollment.Role != CourseRole.Student)
            throw new ForbiddenException("Only students can submit assignments.");
    }

    private static void ValidateSubmissionTiming(Assignment assignment)
    {
        if (!assignment.IsPastDue)
            return;

        if (!assignment.AllowLateSubmission)
            throw new BusinessRuleException("SubmissionClosed", "The due date for this assignment has passed and late submissions are not allowed.");

        if (!assignment.IsWithinLatePenaltyWindow)
            throw new BusinessRuleException("LatePeriodExpired", "The late submission period for this assignment has expired.");
    }

    private static void ValidateDeletionTiming(Assignment assignment)
    {
        if (!assignment.IsPastDue)
            return;

        if (!assignment.AllowLateSubmission)
            throw new BusinessRuleException("DeletionNotAllowed", "Cannot delete submission after the due date.");

        if (!assignment.IsWithinLatePenaltyWindow)
            throw new BusinessRuleException("DeletionNotAllowed", "Cannot delete submission after the late submission period has expired.");
    }

    #endregion
}
