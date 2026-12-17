using Greyboard.Application.Abstractions.Admin.Services;
using Greyboard.Application.Abstractions.CourseManagement.DTOs;
using Greyboard.Application.Abstractions.CourseManagement.Services;
using Greyboard.Application.Abstractions.UserManagement.Services;
using Greyboard.Application.Abstractions.Notifications.Services;
using Greyboard.Application.CourseManagement.Helpers;
using Greyboard.Application.SharedKernel.Exceptions;
using Greyboard.Domain.Entities.CourseManagement;
using Greyboard.Domain.Entities.CourseManagement.Enums;
using Greyboard.Domain.Entities.Admin.Enums;
using Greyboard.Domain.Entities.Notifications;
using Greyboard.Domain.Entities.Notifications.Enums;
using Microsoft.Extensions.Logging;
using FCAI.Greyboard.Domain.Repositories;

namespace Greyboard.Application.CourseManagement.Services;

public class EnrollmentService : IEnrollmentService
{
    private readonly IUnitOfWork _unitOfWork;
    private readonly ICourseEnrollmentRepository _enrollmentRepository;
    private readonly IIdentityService _identityService;
    private readonly IAuditLogger _auditLogger;
    private readonly INotificationService _notificationService;
    private readonly ILogger<EnrollmentService> _logger;

    public EnrollmentService(
        IUnitOfWork unitOfWork,
        ICourseEnrollmentRepository enrollmentRepository,
        IIdentityService identityService,
        IAuditLogger auditLogger,
        INotificationService notificationService,
        ILogger<EnrollmentService> logger)
    {
        _unitOfWork = unitOfWork;
        _enrollmentRepository = enrollmentRepository;
        _identityService = identityService;
        _auditLogger = auditLogger;
        _notificationService = notificationService;
        _logger = logger;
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

    public async Task<GetCourseEnrollmentsResponse> GetCourseEnrollmentsAsync(Guid courseId, Guid userId, CancellationToken cancellationToken = default)
    {
        var course = await CourseHelper.GetCourseOrThrowAsync(_unitOfWork, courseId, cancellationToken);
        var enrollment = await CourseHelper.GetEnrollmentIfNotCreatorAsync(_enrollmentRepository, course, userId, cancellationToken);
        CourseHelper.EnsureCreatorOrInstructorAccess(course, userId, enrollment);

        var enrollments = await _enrollmentRepository.GetAcceptedEnrollmentsAsync(courseId, cancellationToken);
        var enrollmentsWithoutCreator = enrollments.Where(e => e.UserId != course.CreatorId).ToList();
        return BuildEnrollmentsResponse(enrollmentsWithoutCreator, course);
    }

    public async Task<GetWaitingListResponse> GetWaitingListAsync(Guid courseId, Guid userId, CancellationToken cancellationToken = default)
    {
        var course = await CourseHelper.GetCourseOrThrowAsync(_unitOfWork, courseId, cancellationToken);
        var enrollment = await CourseHelper.GetEnrollmentIfNotCreatorAsync(_enrollmentRepository, course, userId, cancellationToken);
        CourseHelper.EnsureCreatorOrInstructorAccess(course, userId, enrollment);

        if (!course.AllowWaitlist)
            throw new BusinessRuleException("WaitlistDisabled", "Waitlist is not enabled for this course.");

        var pendingEnrollments = await _enrollmentRepository.GetPendingEnrollmentsAsync(courseId, cancellationToken);

        return new GetWaitingListResponse
        {
            PendingRequests = pendingEnrollments.Select(p => new WaitingListItemResponse
            {
                UserId = p.UserId,
                FirstName = p.FirstName,
                LastName = p.LastName,
                Email = p.Email,
                ProfilePicUrl = p.ProfilePicUrl,
                StudentIdInCourse = p.StudentIdInCourse,
                RequestedAt = p.RequestedAt
            }).ToList()
        };
    }

    public async Task RespondToEnrollmentAsync(Guid courseId, Guid userId, RespondToEnrollmentRequest request, CancellationToken cancellationToken = default)
    {
        await _unitOfWork.ExecuteInTransactionAsync(async ct =>
        {
            var course = await CourseHelper.GetCourseForUpdateOrThrowAsync(_unitOfWork, courseId, ct);
            var requesterEnrollment = await CourseHelper.GetEnrollmentIfNotCreatorAsync(_enrollmentRepository, course, userId, ct);
            CourseHelper.EnsureCreatorOrInstructorAccess(course, userId, requesterEnrollment);
            ValidateCourseAllowsWaitlist(course);

            var targetEnrollment = await _enrollmentRepository.GetEnrollmentForUpdateAsync(courseId, request.EnrollmentUserId, ct);
            ValidatePendingEnrollment(targetEnrollment, request.EnrollmentUserId);

            if (request.Response == EnrollmentResponse.Accept)
            {
                await AcceptEnrollmentAsync(course, targetEnrollment!, userId, ct);
            }
            else
            {
                targetEnrollment!.Reject(userId);
            }

            await _unitOfWork.SaveChangesAsync(ct);
            
            if (request.Response == EnrollmentResponse.Accept)
            {
                var (notifTitle, notifMessage) = NotificationMessages.AcceptedInCourse(course.CourseName);
                await _notificationService.CreateNotificationForUserAsync(
                    request.EnrollmentUserId,
                    courseId,
                    NotificationType.AcceptedInCourse,
                    notifTitle,
                    notifMessage,
                    null,
                    ct);
            }

            var userName = await GetUserNameAsync(userId, ct);
            var actionDescription = request.Response == EnrollmentResponse.Accept ? "Accepted" : "Rejected";
            await _auditLogger.RecordAuditLogAsync(userId, userName, AuditAction.Update, AuditEntityType.Enrollment,
                $"CourseId: {courseId}, UserId: {request.EnrollmentUserId}", $"{actionDescription} enrollment request for user '{request.EnrollmentUserId}' in course '{course.CourseName}'", cancellationToken: ct);
        }, cancellationToken);
    }

    public async Task<RespondToEnrollmentsBulkResponse> RespondToEnrollmentsBulkAsync(Guid courseId, Guid userId, RespondToEnrollmentsBulkRequest request, CancellationToken cancellationToken = default)
    {
        return await _unitOfWork.ExecuteInTransactionAsync(async ct =>
        {
            var course = await CourseHelper.GetCourseForUpdateOrThrowAsync(_unitOfWork, courseId, ct);
            var requesterEnrollment = await CourseHelper.GetEnrollmentIfNotCreatorAsync(_enrollmentRepository, course, userId, ct);
            CourseHelper.EnsureCreatorOrInstructorAccess(course, userId, requesterEnrollment);
            ValidateCourseAllowsWaitlist(course);

            var targetEnrollments = await _enrollmentRepository.GetEnrollmentsByUserIdsForUpdateAsync(courseId, request.EnrollmentUserIds, ct);

            ValidateBulkEnrollments(targetEnrollments, request.EnrollmentUserIds);

            var pendingEnrollments = targetEnrollments
                .Where(e => e.EnrollmentStatus == EnrollmentStatus.Pending && !e.IsDeleted)
                .OrderBy(e => e.CreatedOn)
                .ToList();

            if (request.Response == EnrollmentResponse.Accept)
            {
                return await AcceptEnrollmentsBulkAsync(course, pendingEnrollments, userId, ct);
            }

            foreach (var enrollment in pendingEnrollments)
            {
                enrollment.Reject(userId);
            }

            await _unitOfWork.SaveChangesAsync(ct);

            var userName = await GetUserNameAsync(userId, ct);
            var targetIds = string.Join(", ", pendingEnrollments.Select(e => e.UserId));
            await _auditLogger.RecordAuditLogAsync(userId, userName, AuditAction.Update, AuditEntityType.Enrollment,
                course.Id.ToString(), $"Bulk rejected {pendingEnrollments.Count} enrollment requests in course '{course.CourseName}'. Target User IDs: {targetIds}", cancellationToken: ct);

            return new RespondToEnrollmentsBulkResponse
            {
                TotalProcessed = pendingEnrollments.Count,
                RejectedCount = pendingEnrollments.Count
            };
        }, cancellationToken);
    }

    public async Task ManageEnrollmentAsync(Guid courseId, Guid userId, ManageEnrollmentRequest request, CancellationToken cancellationToken = default)
    {
        await _unitOfWork.ExecuteInTransactionAsync(async ct =>
        {
            var course = await CourseHelper.GetCourseForUpdateOrThrowAsync(_unitOfWork, courseId, ct);
            var requesterEnrollment = await CourseHelper.GetEnrollmentIfNotCreatorAsync(_enrollmentRepository, course, userId, ct);
            CourseHelper.EnsureCreatorOrInstructorAccess(course, userId, requesterEnrollment);

            var targetEnrollment = await _enrollmentRepository.GetEnrollmentForUpdateAsync(courseId, request.EnrollmentUserId, ct);
            ValidateAcceptedEnrollment(targetEnrollment, request.EnrollmentUserId);

            bool isRequesterCreator = course.CreatorId == userId;

            if (request.Action == EnrollmentAction.Remove)
            {
                HandleRemoveEnrollment(course, targetEnrollment!, userId, isRequesterCreator);
            }
            else
            {
                HandleAssignInstructor(course, targetEnrollment!, isRequesterCreator);
            }

            await _unitOfWork.SaveChangesAsync(ct);

            if (request.Action != EnrollmentAction.Remove)
            {
                var (notifTitle, notifMessage) = NotificationMessages.AssignedAsInstructor(course.CourseName);
                await _notificationService.CreateNotificationForUserAsync(
                    request.EnrollmentUserId,
                    courseId,
                    NotificationType.AssignedAsInstructor,
                    notifTitle,
                    notifMessage,
                    null,
                    ct);
            }

            var userName = await GetUserNameAsync(userId, ct);
            if (request.Action == EnrollmentAction.Remove)
            {
                await _auditLogger.RecordAuditLogAsync(userId, userName, AuditAction.Delete, AuditEntityType.Enrollment,
                    $"CourseId: {courseId}, UserId: {request.EnrollmentUserId}", $"Removed user '{request.EnrollmentUserId}' from course '{course.CourseName}'", cancellationToken: ct);
            }
            else
            {
                await _auditLogger.RecordAuditLogAsync(userId, userName, AuditAction.Update, AuditEntityType.Enrollment,
                    $"CourseId: {courseId}, UserId: {request.EnrollmentUserId}", $"Assigned instructor role to user '{request.EnrollmentUserId}' in course '{course.CourseName}'", cancellationToken: ct);
            }
        }, cancellationToken);
    }

    public async Task ResetStudentDeviceAsync(Guid courseId, Guid userId, Guid studentUserId, CancellationToken cancellationToken = default)
    {
        var course = await CourseHelper.GetCourseOrThrowAsync(_unitOfWork, courseId, cancellationToken);
        var requesterEnrollment = await CourseHelper.GetEnrollmentIfNotCreatorAsync(_enrollmentRepository, course, userId, cancellationToken);
        CourseHelper.EnsureCreatorOrInstructorAccess(course, userId, requesterEnrollment);

        var targetEnrollment = await _enrollmentRepository.GetEnrollmentForUpdateAsync(courseId, studentUserId, cancellationToken);
        ValidateAcceptedEnrollment(targetEnrollment, studentUserId);

        if (targetEnrollment!.Role != CourseRole.Student)
            throw new BusinessRuleException("NotAStudent", "Single-device binding only applies to students.");

        targetEnrollment.ResetBoundDevice();
        await _unitOfWork.SaveChangesAsync(cancellationToken);

        var userName = await GetUserNameAsync(userId, cancellationToken);
        await _auditLogger.RecordAuditLogAsync(
            userId,
            userName,
            AuditAction.Update,
            AuditEntityType.Enrollment,
            $"CourseId: {courseId}, UserId: {studentUserId}",
            $"Reset bound device for student '{studentUserId}' in course '{course.CourseName}'",
            cancellationToken: cancellationToken);
    }

    private static void ValidateCourseAllowsWaitlist(Course course)
    {
        if (!course.AllowWaitlist)
            throw new BusinessRuleException("WaitlistDisabled", "Waitlist is not enabled for this course.");
    }

    private static void ValidatePendingEnrollment(CourseEnrollment? enrollment, Guid enrollmentUserId)
    {
        if (enrollment is null)
            throw new NotFoundException($"Enrollment for user '{enrollmentUserId}' was not found in this course.");

        if (enrollment.IsDeleted)
            throw new BusinessRuleException("EnrollmentDeleted", "This enrollment has been removed.");

        if (enrollment.EnrollmentStatus != EnrollmentStatus.Pending)
            throw new BusinessRuleException("EnrollmentNotPending", $"This enrollment is already '{enrollment.EnrollmentStatus}'. Only pending enrollments can be responded to.");
    }

    private static void ValidateAcceptedEnrollment(CourseEnrollment? enrollment, Guid enrollmentUserId)
    {
        if (enrollment is null)
            throw new NotFoundException($"Enrollment for user '{enrollmentUserId}' was not found in this course.");

        if (enrollment.IsDeleted)
            throw new BusinessRuleException("EnrollmentDeleted", "This enrollment has already been removed.");

        if (enrollment.EnrollmentStatus != EnrollmentStatus.Accepted)
            throw new BusinessRuleException("EnrollmentNotAccepted", "Only accepted enrollments can be managed.");
    }

    private static void ValidateBulkEnrollments(List<CourseEnrollment> found, List<Guid> requestedIds)
    {
        var foundIds = found.Select(e => e.UserId).ToHashSet();
        var missingIds = requestedIds.Where(id => !foundIds.Contains(id)).ToList();

        if (missingIds.Count > 0)
            throw new NotFoundException($"Enrollments not found for users: {string.Join(", ", missingIds)}");

        var nonPending = found.Where(e => e.EnrollmentStatus != EnrollmentStatus.Pending || e.IsDeleted).ToList();
        if (nonPending.Count > 0)
        {
            var nonPendingIds = string.Join(", ", nonPending.Select(e => e.UserId));
            throw new BusinessRuleException("EnrollmentsNotPending", $"The following enrollments are not in pending status: {nonPendingIds}");
        }
    }

    private async Task AcceptEnrollmentAsync(Course course, CourseEnrollment enrollment, Guid respondedById, CancellationToken cancellationToken)
    {
        if (course.IsFull)
            throw new BusinessRuleException("CourseFull", "Cannot accept this enrollment. The course has reached its maximum number of students.");

        enrollment.Accept(respondedById);
        course.IncrementEnrollmentCount();

        if (course.IdGenType == StudentIdGenerationType.Auto)
        {
            var maxId = await _enrollmentRepository.GetMaxAutoStudentIdAsync(course.Id, cancellationToken);
            enrollment.SetStudentId((maxId + 1).ToString());
        }
    }

    private async Task<RespondToEnrollmentsBulkResponse> AcceptEnrollmentsBulkAsync(
        Course course, List<CourseEnrollment> pendingEnrollments, Guid respondedById, CancellationToken cancellationToken)
    {
        int acceptedCount = 0;
        int rejectedDueToCapacity = 0;
        int currentMaxStudentId = 0;
        var acceptedUserIds = new List<Guid>();

        if (course.IdGenType == StudentIdGenerationType.Auto)
        {
            currentMaxStudentId = await _enrollmentRepository.GetMaxAutoStudentIdAsync(course.Id, cancellationToken);
        }

        foreach (var enrollment in pendingEnrollments)
        {
            if (course.IsFull)
            {
                enrollment.Reject(respondedById, "Course capacity reached.");
                rejectedDueToCapacity++;
                continue;
            }

            enrollment.Accept(respondedById);
            course.IncrementEnrollmentCount();
            acceptedCount++;
            acceptedUserIds.Add(enrollment.UserId);

            if (course.IdGenType == StudentIdGenerationType.Auto)
            {
                currentMaxStudentId++;
                enrollment.SetStudentId(currentMaxStudentId.ToString());
            }
        }

        await _unitOfWork.SaveChangesAsync(cancellationToken);

        if (acceptedUserIds.Count > 0)
        {
            var (notifTitle, notifMessage) = NotificationMessages.AcceptedInCourse(course.CourseName);
            foreach (var uid in acceptedUserIds)
            {
                try
                {
                    await _notificationService.CreateNotificationForUserAsync(
                        uid,
                        course.Id,
                        NotificationType.AcceptedInCourse,
                        notifTitle,
                        notifMessage,
                        null,
                        cancellationToken);
                }
                catch (Exception ex)
                {
                    _logger.LogError(ex, "Failed sending AcceptedInCourse notification to user {UserId} for course {CourseId}.", uid, course.Id);
                }
            }
        }

        var userName = await GetUserNameAsync(respondedById, cancellationToken);
        var targetIds = string.Join(", ", pendingEnrollments.Select(e => e.UserId));
        await _auditLogger.RecordAuditLogAsync(respondedById, userName, AuditAction.Update, AuditEntityType.Enrollment,
            course.Id.ToString(), $"Bulk accepted {acceptedCount} enrollment requests (Rejected {rejectedDueToCapacity} due to capacity) in course '{course.CourseName}'. Target User IDs: {targetIds}", cancellationToken: cancellationToken);

        return new RespondToEnrollmentsBulkResponse
        {
            TotalProcessed = pendingEnrollments.Count,
            AcceptedCount = acceptedCount,
            RejectedDueToCapacityCount = rejectedDueToCapacity
        };
    }

    private static void HandleRemoveEnrollment(Course course, CourseEnrollment targetEnrollment, Guid userId, bool isRequesterCreator)
    {
        if (targetEnrollment.Role == CourseRole.Instructor && !isRequesterCreator)
            throw new ForbiddenException("Only the course creator can remove instructors.");

        if (targetEnrollment.Role == CourseRole.Student)
            course.DecrementEnrollmentCount();

        targetEnrollment.Remove(userId);
    }

    private static void HandleAssignInstructor(Course course, CourseEnrollment targetEnrollment, bool isRequesterCreator)
    {
        if (!isRequesterCreator)
            throw new ForbiddenException("Only the course creator can assign the instructor role.");

        if (targetEnrollment.Role == CourseRole.Instructor)
            throw new BusinessRuleException("AlreadyInstructor", "This member is already an instructor.");

        targetEnrollment.PromoteToInstructor();
        course.DecrementEnrollmentCount();
    }

    private static GetCourseEnrollmentsResponse BuildEnrollmentsResponse(List<EnrollmentMemberProjection> enrollments, Course course)
    {
        var items = enrollments.Select(e => new CourseEnrollmentItemResponse
        {
            UserId = e.UserId,
            FirstName = e.FirstName,
            LastName = e.LastName,
            Email = e.Email,
            ProfilePicUrl = e.ProfilePicUrl,
            StudentIdInCourse = e.StudentIdInCourse,
            Role = e.Role == CourseRole.Instructor ? "Instructor" : "Student",
            EnrollmentRequestedAt = e.EnrollmentRequestedAt,
            BoundDeviceName = e.BoundDeviceName,
            BoundDevicePlatform = e.BoundDevicePlatform,
            DeviceBoundAt = e.DeviceBoundAt
        }).ToList();

        return new GetCourseEnrollmentsResponse
        {
            NumberOfStudents = course.NumberOfStudentsEnrolled,
            Enrollments = items
        };
    }
}
