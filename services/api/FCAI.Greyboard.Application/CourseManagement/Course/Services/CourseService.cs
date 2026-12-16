using FCAI.Greyboard.Application.Abstraction.SharedKernel.Services;
using FCAI.Greyboard.Domain.Entities.Classwork.Assignment;
using FCAI.Greyboard.Domain.Entities.Classwork.Attendance;
using FCAI.Greyboard.Domain.Entities.Classwork.Grade;
using FCAI.Greyboard.Domain.Entities.Classwork.Quiz;
using Greyboard.Application.Abstractions.Admin.Services;
using Greyboard.Application.Abstractions.CourseManagement.DTOs;
using Greyboard.Application.Abstractions.CourseManagement.Enums;
using Greyboard.Application.Abstractions.CourseManagement.Services;
using Greyboard.Application.Abstractions.Notifications.Services;
using INotificationService = Greyboard.Application.Abstractions.Notifications.Services.INotificationService;
using NotificationType = Greyboard.Domain.Entities.Notifications.Enums.NotificationType;
using Greyboard.Application.Abstractions.SharedKernel.DTOs;
using Greyboard.Application.Abstractions.UserManagement.Services;
using Greyboard.Application.CourseManagement.Helpers;
using Greyboard.Application.SharedKernel.Exceptions;
using Greyboard.Domain.Entities.Announcement;
using AnnouncementEntity = Greyboard.Domain.Entities.Announcement.Announcement;
using Greyboard.Domain.Entities.Calendar;
using Greyboard.Domain.Entities.CourseManagement;
using Greyboard.Domain.Entities.CourseManagement.Enums;
using Greyboard.Domain.Entities.Notifications;
using Greyboard.Domain.Entities.Notifications.Enums;
using Greyboard.Domain.Entities.Admin.Enums;
using Microsoft.Extensions.Logging;
using FCAI.Greyboard.Domain.Repositories;

namespace Greyboard.Application.CourseManagement.Services;

public class CourseService : ICourseService
{
    private readonly IUnitOfWork _unitOfWork;
    private readonly ICourseEnrollmentRepository _enrollmentRepository;
    private readonly ICourseRepository _courseRepository;
    private readonly IFileStorageService _fileStorageService;
    private readonly IIdentityService _identityService;
    private readonly IAuditLogger _auditLogger;
    private readonly INotificationService _notificationService;
    private readonly ILogger<CourseService> _logger;
    private readonly IClientDeviceContext? _clientDeviceContext;

    public CourseService(
        IUnitOfWork unitOfWork,
        ICourseEnrollmentRepository enrollmentRepository,
        ICourseRepository courseRepository,
        IFileStorageService fileStorageService,
        IIdentityService identityService,
        INotificationService notificationService,
        IAuditLogger auditLogger,
        ILogger<CourseService> logger,
        IClientDeviceContext? clientDeviceContext = null)
    {
        _unitOfWork = unitOfWork;
        _enrollmentRepository = enrollmentRepository;
        _courseRepository = courseRepository;
        _fileStorageService = fileStorageService;
        _identityService = identityService;
        _auditLogger = auditLogger;
        _notificationService = notificationService;
        _logger = logger;
        _clientDeviceContext = clientDeviceContext;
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

    public async Task<CreateCourseResponse> CreateCourseAsync(Guid userId, CreateOrUpdateCourseRequest request, Stream? coverImageStream = null, string? coverImageFileName = null, string? coverImageContentType = null, CancellationToken cancellationToken = default)
    {
        string? finalCoverImageUrl = request.CoverImageUrl;

        if (coverImageStream is not null && !string.IsNullOrEmpty(coverImageFileName))
        {
            var storageResult = await _fileStorageService.SaveFileAsync(
                coverImageStream,
                coverImageFileName,
                "courses/covers",
                new FileStorageOptions { ContentType = coverImageContentType, GenerateUniqueName = true },
                cancellationToken);

            if (storageResult.Success)
            {
                finalCoverImageUrl = storageResult.Url ?? storageResult.FilePath;
            }
        }

        return await _unitOfWork.ExecuteInTransactionAsync(async ct =>
        {
            var generatedCode = await GenerateUniqueCodeAsync(ct);

            var course = Course.Create(
                userId,
                request.CourseName,
                generatedCode,
                request.IdGenType,
                request.CourseCode,
                request.Description,
                request.MaxStudents,
                request.AllowWaitlist,
                request.SpecifiedDomain,
                request.Visibility,
                finalCoverImageUrl,
                request.CoursePolicy,
                request.GradingPolicy,
                request.AllowDownloads ?? false,
                request.RestrictToSingleDevice ?? false);

            await _unitOfWork.Repository<Course, Guid>().AddAsync(course, ct);

            if (string.IsNullOrWhiteSpace(course.CoverImageUrl))
            {
                var defaultCoverUrl = GetRandomDefaultCoverImage();
                course.Update(
                    course.CourseName,
                    course.CourseCode,
                    course.Description,
                    defaultCoverUrl,
                    course.Visibility,
                    course.MaxStudents,
                    course.AllowWaitlist,
                    course.SpecifiedDomain,
                    course.IdGenType,
                    course.CoursePolicy,
                    course.GradingPolicy);
            }

            var enrollment = CourseEnrollment.CreateInstructorAssignment(course.Id, userId, userId);
            await _enrollmentRepository.AddAsync(enrollment, ct);

            await _unitOfWork.SaveChangesAsync(ct);

            var userName = await GetUserNameAsync(userId, ct);
            await _auditLogger.RecordAuditLogAsync(userId, userName, AuditAction.Create, AuditEntityType.Course,
                course.Id.ToString(), $"Created course '{course.CourseName}' ({course.CourseCode})", cancellationToken: ct);

            return CreateCourseResponse.FromCourse(course);
        }, cancellationToken);
    }

    public async Task<GetCourseResponse> GetCourseByIdAsync(Guid courseId, Guid userId, CancellationToken cancellationToken = default)
    {
        var course = await CourseHelper.GetCourseOrThrowAsync(_unitOfWork, courseId, cancellationToken);

        var enrollment = await _enrollmentRepository.GetEnrollmentAsync(course.Id, userId, cancellationToken);

        var userRole = ResolveUserRole(course, userId, enrollment);

        var studentIdInCourse = enrollment?.Role == CourseRole.Student && enrollment.EnrollmentStatus == EnrollmentStatus.Accepted
            ? enrollment.StudentIdInCourse
            : null;

        return GetCourseResponse.FromCourse(course, userRole, studentIdInCourse);
    }

    public async Task<GetCourseResponse> UpdateCourseByIdAsync(Guid courseId, Guid userId, CreateOrUpdateCourseRequest request, Stream? coverImageStream = null, string? coverImageFileName = null, string? coverImageContentType = null, CancellationToken cancellationToken = default)
    {
        var course = await CourseHelper.GetCourseForUpdateOrThrowAsync(_unitOfWork, courseId, cancellationToken);

        if (course.CreatorId != userId)
            throw new ForbiddenException("Only the course creator can update this course.");

        string? finalCoverImageUrl = request.CoverImageUrl;

        if (coverImageStream is not null && !string.IsNullOrEmpty(coverImageFileName))
        {
            var storageResult = await _fileStorageService.SaveFileAsync(
                coverImageStream,
                coverImageFileName,
                "courses/covers",
                new FileStorageOptions { ContentType = coverImageContentType, GenerateUniqueName = true },
                cancellationToken);

            if (storageResult.Success)
            {
                finalCoverImageUrl = storageResult.Url ?? storageResult.FilePath;
            }
        }

        var wasWaitlistEnabled = course.AllowWaitlist;

        course.Update(
            request.CourseName,
            request.CourseCode,
            request.Description,
            finalCoverImageUrl,
            request.Visibility,
            request.MaxStudents,
            request.AllowWaitlist,
            request.SpecifiedDomain,
            request.IdGenType,
            request.CoursePolicy,
            request.GradingPolicy,
            request.AllowDownloads,
            request.RestrictToSingleDevice);

        if (wasWaitlistEnabled && !request.AllowWaitlist)
        {
            await HandleWaitlistDisablingAsync(course, request.MaxStudents, userId, cancellationToken);
        }

        await _unitOfWork.SaveChangesAsync(cancellationToken);

        var userName = await GetUserNameAsync(userId, cancellationToken);
        await _auditLogger.RecordAuditLogAsync(userId, userName, AuditAction.Update, AuditEntityType.Course,
            course.Id.ToString(), $"Updated course '{course.CourseName}' ({course.CourseCode})", cancellationToken: cancellationToken);

        return GetCourseResponse.FromCourse(course, CourseUserRole.Creator);
    }

    public async Task<GetCourseResponse> ArchiveCourseAsync(Guid courseId, Guid userId, CancellationToken cancellationToken = default)
    {
        var course = await CourseHelper.GetCourseForUpdateOrThrowAsync(_unitOfWork, courseId, cancellationToken);

        if (course.CreatorId != userId)
            throw new ForbiddenException("Only the course creator can archive this course.");

        if (course.Status == CourseStatus.Archived)
            throw new BusinessRuleException("CourseAlreadyArchived", "This course is already archived.");

        course.Archive();
        await _unitOfWork.SaveChangesAsync(cancellationToken);

        var userName = await GetUserNameAsync(userId, cancellationToken);
        await _auditLogger.RecordAuditLogAsync(userId, userName, AuditAction.CourseArchive, AuditEntityType.Course,
            course.Id.ToString(), $"Archived course '{course.CourseName}' ({course.CourseCode})", cancellationToken: cancellationToken);

        return GetCourseResponse.FromCourse(course, CourseUserRole.Creator);
    }

    public async Task<GetCourseResponse> UnarchiveCourseAsync(Guid courseId, Guid userId, CancellationToken cancellationToken = default)
    {
        var course = await CourseHelper.GetCourseForUpdateOrThrowAsync(_unitOfWork, courseId, cancellationToken);

        if (course.CreatorId != userId)
            throw new ForbiddenException("Only the course creator can unarchive this course.");

        if (course.Status == CourseStatus.Active)
            throw new BusinessRuleException("CourseAlreadyActive", "This course is already active.");

        course.Activate();
        await _unitOfWork.SaveChangesAsync(cancellationToken);

        var userName = await GetUserNameAsync(userId, cancellationToken);
        await _auditLogger.RecordAuditLogAsync(userId, userName, AuditAction.CourseActivate, AuditEntityType.Course,
            course.Id.ToString(), $"Unarchived course '{course.CourseName}' ({course.CourseCode})", cancellationToken: cancellationToken);

        return GetCourseResponse.FromCourse(course, CourseUserRole.Creator);
    }

    public async Task LeaveCourseAsync(Guid courseId, Guid userId, CancellationToken cancellationToken = default)
    {
        await _unitOfWork.ExecuteInTransactionAsync(async ct =>
        {
            var course = await CourseHelper.GetCourseForUpdateOrThrowAsync(_unitOfWork, courseId, ct);

            if (course.CreatorId == userId)
                throw new ForbiddenException("The course creator cannot leave the course.");

            var enrollment = await _enrollmentRepository.GetEnrollmentForUpdateAsync(courseId, userId, ct);

            if (enrollment is null || enrollment.EnrollmentStatus != EnrollmentStatus.Accepted)
                throw new ForbiddenException("You are not an active member of this course.");

            enrollment.Leave();

            if (enrollment.Role == CourseRole.Student)
                course.DecrementEnrollmentCount();

            await _unitOfWork.SaveChangesAsync(ct);

            var userName = await GetUserNameAsync(userId, ct);
            await _auditLogger.RecordAuditLogAsync(userId, userName, AuditAction.Delete, AuditEntityType.Enrollment,
                $"CourseId: {course.Id}, UserId: {userId}", $"Left course '{course.CourseName}'", cancellationToken: ct);
        }, cancellationToken);
    }

    public Task DeleteCourseAsync(Guid courseId, Guid userId, CancellationToken cancellationToken = default)
    {
        return DeleteCourseAsync(
            courseId,
            userId,
            new DeleteCourseOptionsRequest { DeleteCourse = true },
            cancellationToken);
    }

    public async Task DeleteCourseAsync(Guid courseId, Guid userId, DeleteCourseOptionsRequest options, CancellationToken cancellationToken = default)
    {
        ArgumentNullException.ThrowIfNull(options);

        if (!options.DeleteCourse && !options.HasAnyDataSelection)
            throw new BadRequestException("Please select the course or at least one course data section to remove.");

        var removedSections = new List<string>();
        string courseName = string.Empty;

        await _unitOfWork.ExecuteInTransactionAsync(async ct =>
        {
            var course = await _unitOfWork.Repository<Course, Guid>().GetByIdForUpdateAsync(courseId, ct);

            if (course is null)
                throw NotFoundException.ForEntity<Course>(courseId);

            if (course.CreatorId != userId)
                throw new ForbiddenException("Only the course creator can delete this course or its data.");

            if (course.IsDeleted)
                throw new BusinessRuleException("CourseAlreadyDeleted", "This course has already been deleted.");

            courseName = course.CourseName;
            var deletedBy = userId.ToString();
            var deletedGradeItemIds = new HashSet<Guid>();
            var deletedCalendarEventIds = new HashSet<Guid>();

            if (options.DeleteAnnouncements)
            {
                var announcementRepo = _unitOfWork.Repository<AnnouncementEntity, Guid>();
                var announcements = await announcementRepo.GetAsync(a => a.CourseId == courseId, ct);
                if (announcements.Count > 0)
                {
                    var announcementIds = announcements.Select(a => a.Id).ToList();
                    var commentRepo = _unitOfWork.Repository<AnnouncementComment, Guid>();
                    var comments = await commentRepo.GetAsync(c => announcementIds.Contains(c.AnnouncementId), ct);
                    if (comments.Count > 0) commentRepo.DeleteRange(comments);

                    var attachmentRepo = _unitOfWork.Repository<AnnouncementAttachment, Guid>();
                    var attachments = await attachmentRepo.GetAsync(a => announcementIds.Contains(a.AnnouncementId), ct);
                    if (attachments.Count > 0) attachmentRepo.DeleteRange(attachments);

                    announcementRepo.DeleteRange(announcements);
                }
                removedSections.Add("Announcements");
            }

            if (options.DeleteClasswork)
            {
                var assignmentRepo = _unitOfWork.Repository<Assignment, Guid>();
                var assignments = await assignmentRepo.GetAsync(a => a.CourseId == courseId, ct);
                var assignmentIds = assignments.Select(a => a.Id).ToList();
                if (assignments.Count > 0)
                {
                    assignmentRepo.DeleteRange(assignments);
                }

                var quizRepo = _unitOfWork.Repository<Quiz, Guid>();
                var quizzes = await quizRepo.GetAsync(q => q.CourseId == courseId, ct);
                var quizIds = quizzes.Select(q => q.Id).ToList();
                if (quizzes.Count > 0)
                {
                    quizRepo.DeleteRange(quizzes);
                }

                // Soft-delete GradeItems linked to deleted assignments/quizzes (unless DeleteGrades removes all)
                if (!options.DeleteGrades && (assignmentIds.Count > 0 || quizIds.Count > 0))
                {
                    var gradeItemRepo = _unitOfWork.Repository<GradeItem, Guid>();
                    var linkedGradeItems = await gradeItemRepo.GetAsync(
                        gi => gi.CourseId == courseId &&
                              ((gi.AssignmentId.HasValue && assignmentIds.Contains(gi.AssignmentId.Value)) ||
                               (gi.QuizId.HasValue && quizIds.Contains(gi.QuizId.Value))),
                        ct);

                    var toDelete = linkedGradeItems.Where(g => deletedGradeItemIds.Add(g.Id)).ToList();
                    if (toDelete.Count > 0)
                    {
                        var giIds = toDelete.Select(g => g.Id).ToList();
                        var gradeRepo = _unitOfWork.Repository<Grade, Guid>();
                        var grades = await gradeRepo.GetAsync(g => giIds.Contains(g.GradeItemId), ct);
                        if (grades.Count > 0) gradeRepo.DeleteRange(grades);
                        gradeItemRepo.DeleteRange(toDelete);
                    }
                }

                // Soft-delete CalendarEvents linked to deleted assignments/quizzes (unless DeleteCalendar removes all)
                if (!options.DeleteCalendar && (assignmentIds.Count > 0 || quizIds.Count > 0))
                {
                    var linkedIds = assignmentIds.Concat(quizIds).ToList();
                    var calendarRepo = _unitOfWork.Repository<CalendarEvent, Guid>();
                    var linkedEvents = await calendarRepo.GetAsync(
                        e => e.CourseId == courseId && e.LinkedEntityId.HasValue && linkedIds.Contains(e.LinkedEntityId.Value),
                        ct);
                    var toDelete = linkedEvents.Where(e => deletedCalendarEventIds.Add(e.Id)).ToList();
                    if (toDelete.Count > 0) calendarRepo.DeleteRange(toDelete);
                }

                removedSections.Add("Classwork");
            }

            if (options.DeleteContent)
            {
                var moduleRepo = _unitOfWork.Repository<MaterialModule, Guid>();
                var modules = await moduleRepo.GetAsync(m => m.CourseId == courseId, ct);
                if (modules.Count > 0)
                {
                    var moduleIds = modules.Select(m => m.Id).ToList();
                    var materialRepo = _unitOfWork.Repository<CourseMaterial, Guid>();
                    var materials = await materialRepo.GetAsync(m => moduleIds.Contains(m.ModuleId), ct);
                    if (materials.Count > 0) materialRepo.DeleteRange(materials);
                    moduleRepo.DeleteRange(modules);
                }
                removedSections.Add("Content");
            }

            if (options.DeletePeople)
            {
                var enrollments = await _enrollmentRepository.GetAllActiveEnrollmentsForUpdateAsync(courseId, ct);
                foreach (var enrollment in enrollments)
                {
                    if (enrollment.UserId == course.CreatorId)
                        continue;

                    enrollment.Remove(userId);
                }
                course.ResetEnrollmentCount();
                removedSections.Add("People");
            }

            if (options.DeleteCalendar)
            {
                var calendarRepo = _unitOfWork.Repository<CalendarEvent, Guid>();
                var events = await calendarRepo.GetAsync(e => e.CourseId == courseId, ct);
                var toDelete = events.Where(e => deletedCalendarEventIds.Add(e.Id)).ToList();
                if (toDelete.Count > 0) calendarRepo.DeleteRange(toDelete);
                removedSections.Add("Calendar");
            }

            if (options.DeleteAttendance)
            {
                var attendanceRepo = _unitOfWork.Repository<Attendance, Guid>();
                var attendances = await attendanceRepo.GetAsync(a => a.CourseId == courseId, ct);
                if (attendances.Count > 0)
                {
                    var attendanceIds = attendances.Select(a => a.Id).ToList();
                    var qrRepo = _unitOfWork.Repository<QRCode, Guid>();
                    var qrCodes = await qrRepo.GetAsync(q => attendanceIds.Contains(q.AttendanceId), ct);
                    if (qrCodes.Count > 0) qrRepo.DeleteRange(qrCodes);

                    if (!options.DeleteGrades)
                    {
                        var gradeItemRepo = _unitOfWork.Repository<GradeItem, Guid>();
                        var linkedGradeItems = await gradeItemRepo.GetAsync(
                            gi => gi.CourseId == courseId && gi.AttendanceId.HasValue && attendanceIds.Contains(gi.AttendanceId.Value),
                            ct);
                        var toDelete = linkedGradeItems.Where(g => deletedGradeItemIds.Add(g.Id)).ToList();
                        if (toDelete.Count > 0)
                        {
                            var giIds = toDelete.Select(g => g.Id).ToList();
                            var gradeRepo = _unitOfWork.Repository<Grade, Guid>();
                            var grades = await gradeRepo.GetAsync(g => giIds.Contains(g.GradeItemId), ct);
                            if (grades.Count > 0) gradeRepo.DeleteRange(grades);
                            gradeItemRepo.DeleteRange(toDelete);
                        }
                    }

                    attendanceRepo.DeleteRange(attendances);
                }
                removedSections.Add("Attendance");
            }

            if (options.DeleteGrades)
            {
                var gradeItemRepo = _unitOfWork.Repository<GradeItem, Guid>();
                var gradeItems = await gradeItemRepo.GetAsync(gi => gi.CourseId == courseId, ct);
                var toDelete = gradeItems.Where(g => deletedGradeItemIds.Add(g.Id)).ToList();
                if (toDelete.Count > 0)
                {
                    var giIds = toDelete.Select(g => g.Id).ToList();
                    var gradeRepo = _unitOfWork.Repository<Grade, Guid>();
                    var grades = await gradeRepo.GetAsync(g => giIds.Contains(g.GradeItemId), ct);
                    if (grades.Count > 0) gradeRepo.DeleteRange(grades);
                    gradeItemRepo.DeleteRange(toDelete);
                }
                removedSections.Add("Grades");
            }

            if (options.DeleteCourse)
            {
                course.MarkAsDeleted(deletedBy);
            }

            await _unitOfWork.SaveChangesAsync(ct);
        }, cancellationToken);

        var userName = await GetUserNameAsync(userId, cancellationToken);
        var auditDescription = options.DeleteCourse
            ? (removedSections.Count > 0
                ? $"Deleted course '{courseName}' along with: {string.Join(", ", removedSections)}"
                : $"Deleted course '{courseName}'")
            : $"Cleared data ({string.Join(", ", removedSections)}) from course '{courseName}'";

        await _auditLogger.RecordAuditLogAsync(userId, userName, AuditAction.Delete, AuditEntityType.Course,
            courseId.ToString(), auditDescription, cancellationToken: cancellationToken);
    }

    public async Task<List<CourseListItemResponse>> GetEnrolledCoursesAsync(Guid userId, string? search = null, CancellationToken cancellationToken = default)
    {
        var projections = await _courseRepository.GetEnrolledCoursesAsync(userId, search, cancellationToken);

        return projections
            .Select(p => CourseListItemResponse.FromProjection(p, ResolveRoleFromProjection(p, userId)))
            .ToList();
    }

    public async Task<PaginatedResponse<CourseListItemResponse>> GetAllPublicCoursesAsync(Guid userId, string? search, int pageIndex, int pageSize, CancellationToken cancellationToken = default)
    {
        var (items, totalCount) = await _courseRepository.GetPublicCoursesNotEnrolledAsync(userId, search, pageIndex, pageSize, cancellationToken);

        var mapped = items
            .Select(p => CourseListItemResponse.FromProjection(p, null))
            .ToList();

        return PaginatedResponse<CourseListItemResponse>.Create(mapped, pageIndex, pageSize, totalCount);
    }

    public async Task<List<CourseListItemResponse>> GetArchivedCoursesAsync(Guid userId, string? search = null, CancellationToken cancellationToken = default)
    {
        var projections = await _courseRepository.GetArchivedEnrolledCoursesAsync(userId, search, cancellationToken);

        return projections
            .Select(p => CourseListItemResponse.FromProjection(p, ResolveRoleFromProjection(p, userId)))
            .ToList();
    }

    public async Task<JoinCourseResponse> JoinCourseAsync(Guid userId, JoinCourseRequest request, CancellationToken cancellationToken = default)
    {
        return await _unitOfWork.ExecuteInTransactionAsync(async ct =>
        {
            var course = await ResolveCourseForJoinAsync(request, ct);

            var existingEnrollment = await _enrollmentRepository.GetEnrollmentIncludingDeletedForUpdateAsync(course.Id, userId, ct);

            await ValidateJoinEligibilityAsync(course, userId, existingEnrollment, ct);

            var resolvedDeviceId = !string.IsNullOrWhiteSpace(request.DeviceId)
                ? request.DeviceId.Trim()
                : _clientDeviceContext?.DeviceId;
            var resolvedDeviceName = !string.IsNullOrWhiteSpace(request.DeviceName)
                ? request.DeviceName.Trim()
                : _clientDeviceContext?.DeviceName;
            var resolvedDevicePlatform = !string.IsNullOrWhiteSpace(request.DevicePlatform)
                ? request.DevicePlatform.Trim()
                : _clientDeviceContext?.ClientPlatform;

            if (course.RestrictToSingleDevice && string.IsNullOrWhiteSpace(resolvedDeviceId))
            {
                throw new BusinessRuleException(
                    "DeviceIdRequired",
                    "This course is restricted to a single device. Please refresh or update your Greyboard app so your device can be registered.");
            }

            CourseEnrollment enrollment;

            if (existingEnrollment is not null && (existingEnrollment.IsDeleted || existingEnrollment.EnrollmentStatus == EnrollmentStatus.Rejected || existingEnrollment.EnrollmentStatus == EnrollmentStatus.Left))
            {
                var studentId = await ResolveStudentIdAsync(course, request.StudentIdInCourse, existingEnrollment, ct);
                
                existingEnrollment.Restore(studentId);
                
                enrollment = existingEnrollment;
            }
            else
            {
                var studentId = await ResolveStudentIdAsync(course, request.StudentIdInCourse, null, ct);
                enrollment = CourseEnrollment.Create(course.Id, userId, studentId);
                await _enrollmentRepository.AddAsync(enrollment, ct);
            }

            if (course.RestrictToSingleDevice && !string.IsNullOrWhiteSpace(resolvedDeviceId))
            {
                enrollment.BindDevice(resolvedDeviceId, resolvedDeviceName, resolvedDevicePlatform);
            }

            if (course.AllowWaitlist)
            {
            }
            else
            {
                if (!course.IsFull)
                {
                    enrollment.Accept(userId);
                    course.IncrementEnrollmentCount();
                }
                else
                {
                    throw new BusinessRuleException("CourseFull", "This course has reached its maximum number of students.");
                }
            }

            await _unitOfWork.SaveChangesAsync(ct);
            
            if (course.AllowWaitlist && enrollment.EnrollmentStatus == EnrollmentStatus.Pending)
            {
                var userProfile = await _identityService.GetUserProfileAsync(userId, ct);
                var fullName = $"{userProfile.FirstName} {userProfile.LastName}";
                var (notifTitle, notifMessage) = NotificationMessages.StudentJoinedWaitList(fullName, course.CourseName);
                
                await _notificationService.CreateNotificationsForInstructorsAsync(
                    course.Id,
                    NotificationType.StudentJoinedWaitList,
                    notifTitle,
                    notifMessage,
                    null,
                    ct);
            }


            var userName = await GetUserNameAsync(userId, ct);
            var statusDesc = enrollment.EnrollmentStatus == EnrollmentStatus.Accepted ? "joined" : "requested to join";
            await _auditLogger.RecordAuditLogAsync(userId, userName, AuditAction.Create, AuditEntityType.Enrollment,
                $"CourseId: {course.Id}, UserId: {userId}", $"User '{userName}' {statusDesc} course '{course.CourseName}'", cancellationToken: ct);

            return JoinCourseResponse.FromEnrollment(course, enrollment);
        }, cancellationToken);
    }

    private static CourseUserRole ResolveRoleFromProjection(CourseListProjection projection, Guid userId)
    {
        if (projection.CreatorId == userId)
            return CourseUserRole.Creator;

        return projection.EnrollmentRole switch
        {
            CourseRole.Instructor => CourseUserRole.Instructor,
            _ => CourseUserRole.Student
        };
    }

    private CourseUserRole ResolveUserRole(Course course, Guid userId, CourseEnrollment? enrollment)
    {
        if (course.CreatorId == userId)
            return CourseUserRole.Creator;

        if (enrollment is null || enrollment.EnrollmentStatus != EnrollmentStatus.Accepted)
            throw new ForbiddenException("You do not have permission to access this course.");

        return enrollment.Role switch
        {
            CourseRole.Instructor => CourseUserRole.Instructor,
            _ => CourseUserRole.Student
        };
    }

    private async Task<string> GenerateUniqueCodeAsync(CancellationToken cancellationToken)
    {
        const string chars = "ABCDEFGHIJKLMNOPQRSTUVWXYZ0123456789";
        var random = Random.Shared;
        string code;

        do
        {
            code = new string(Enumerable.Range(0, 8)
                .Select(_ => chars[random.Next(chars.Length)])
                .ToArray());
        }
        while (await _unitOfWork.Repository<Course, Guid>()
            .ExistsAsync(c => c.GeneratedCode == code, cancellationToken));

        return code;
    }

    private async Task HandleWaitlistDisablingAsync(Course course, int? maxStudents, Guid userId, CancellationToken cancellationToken)
    {
        var pendingEnrollments = await _enrollmentRepository.GetPendingEnrollmentsForUpdateAsync(course.Id, cancellationToken);

        if (pendingEnrollments.Count == 0)
            return;

        if (!maxStudents.HasValue)
        {
            foreach (var enrollment in pendingEnrollments)
            {
                enrollment.Accept(userId);
                course.IncrementEnrollmentCount();
            }
        }
        else
        {
            var availableSlots = maxStudents.Value - course.NumberOfStudentsEnrolled;

            if (availableSlots > 0)
            {
                var enrollmentsToAccept = pendingEnrollments.Take(availableSlots).ToList();

                foreach (var enrollment in enrollmentsToAccept)
                {
                    enrollment.Accept(userId);
                    course.IncrementEnrollmentCount();
                }

                var enrollmentsToReject = pendingEnrollments.Skip(availableSlots);

                foreach (var enrollment in enrollmentsToReject)
                {
                    enrollment.Reject(userId, "Course capacity reached. Waitlist has been disabled.");
                }
            }
            else
            {
                foreach (var enrollment in pendingEnrollments)
                {
                    enrollment.Reject(userId, "Course capacity reached. Waitlist has been disabled.");
                }
            }
        }
    }

    private async Task<Course> ResolveCourseForJoinAsync(JoinCourseRequest request, CancellationToken cancellationToken)
    {
        Course? course;

        if (!string.IsNullOrWhiteSpace(request.GeneratedCode))
        {
            course = _unitOfWork.Repository<Course, Guid>()
                .GetQueryable(trackChanges: true)
                .FirstOrDefault(c => c.GeneratedCode == request.GeneratedCode);

            if (course is null)
                throw new BusinessRuleException("InvalidCourseCode", "The course code you entered is invalid.");
        }
        else
        {
            course = await _unitOfWork.Repository<Course, Guid>()
                .GetByIdForUpdateAsync(request.CourseId!.Value, cancellationToken);

            if (course is null)
                throw NotFoundException.ForEntity<Course>(request.CourseId!.Value);

            if (course.Visibility != CourseVisibility.Public)
                throw new ForbiddenException("This course is not public. Please use the course code to join.");
        }

        if (course.IsDeleted)
            throw new BusinessRuleException("CourseDeleted", "This course has been deleted.");

        return course;
    }

    private async Task ValidateJoinEligibilityAsync(Course course, Guid userId, CourseEnrollment? existingEnrollment, CancellationToken cancellationToken)
    {
        if (course.CreatorId == userId)
            throw new BusinessRuleException("CreatorCannotJoin", "You are the creator of this course and already enrolled as an instructor.");

        if (existingEnrollment is not null && !existingEnrollment.IsDeleted)
        {
            if (existingEnrollment.EnrollmentStatus == EnrollmentStatus.Accepted)
                throw new BusinessRuleException("AlreadyEnrolled", "You are already enrolled in this course.");

            if (existingEnrollment.EnrollmentStatus == EnrollmentStatus.Pending)
                throw new BusinessRuleException("AlreadyOnWaitlist", "You are already on the waiting list for this course.");
        }

        if (course.IsFull && !course.AllowWaitlist)
            throw new BusinessRuleException("CourseFull", "This course has reached its maximum number of students.");

        if (!string.IsNullOrWhiteSpace(course.SpecifiedDomain))
        {
            var userEmail = await _identityService.GetUserEmailAsync(userId, cancellationToken);

            if (string.IsNullOrEmpty(userEmail))
                throw new BusinessRuleException("EmailNotFound", "Unable to verify your email domain.");

            var emailDomain = userEmail.Split('@').LastOrDefault();

            if (!string.Equals(emailDomain, course.SpecifiedDomain, StringComparison.OrdinalIgnoreCase))
                throw new BusinessRuleException("DomainNotAllowed",
                    $"This course requires an account with the domain '@{course.SpecifiedDomain}'. Your current account domain is '@{emailDomain}'.");
        }
    }

    private async Task<string?> ResolveStudentIdAsync(Course course, string? providedStudentId, CourseEnrollment? currentEnrollment, CancellationToken cancellationToken)
    {
        if (course.IdGenType == StudentIdGenerationType.Auto)
        {
            var maxId = await _enrollmentRepository.GetMaxAutoStudentIdAsync(course.Id, cancellationToken);
            return (maxId + 1).ToString();
        }

        if (string.IsNullOrWhiteSpace(providedStudentId))
            throw new BusinessRuleException("StudentIdRequired", "This course requires you to enter your student ID.");

        var trimmedId = providedStudentId.Trim();

        var isTaken = await _enrollmentRepository.IsStudentIdInUseAsync(course.Id, trimmedId, cancellationToken);
        
        if (isTaken)
        {
            if (currentEnrollment is not null && currentEnrollment.StudentIdInCourse == trimmedId)
            {
                return trimmedId;
            }
            
            throw new BusinessRuleException("StudentIdTaken", "The provided student ID is already in use by another student in this course.");
        }

        return trimmedId;
    }

    private static string GetRandomDefaultCoverImage()
    {
        var imageIndex = Random.Shared.Next(1, 5); 
        return $"/uploads/courses/Default Covers/Default Image{imageIndex}.png";
    }
}
