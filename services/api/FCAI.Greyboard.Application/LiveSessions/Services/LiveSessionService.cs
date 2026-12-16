using System.Security.Cryptography;
using FCAI.Greyboard.Domain.Repositories;
using Greyboard.Application.Abstractions.Admin.Services;
using Greyboard.Application.Abstractions.LiveSessions.DTOs;
using Greyboard.Application.Abstractions.LiveSessions.Services;
using Greyboard.Application.Abstractions.Notifications.Services;
using Greyboard.Application.Abstractions.UserManagement.Services;
using Greyboard.Application.CourseManagement.Helpers;
using Greyboard.Application.SharedKernel.Exceptions;
using Greyboard.Domain.Entities.Admin.Enums;
using Greyboard.Domain.Entities.CourseManagement;
using Greyboard.Domain.Entities.CourseManagement.Enums;
using Greyboard.Domain.Entities.LiveSessions;
using Greyboard.Domain.Entities.LiveSessions.Enums;
using Greyboard.Domain.Entities.Notifications.Enums;
using Microsoft.Extensions.Logging;

namespace Greyboard.Application.LiveSessions.Services;

public class LiveSessionService : ILiveSessionService
{
    private static readonly HashSet<string> ProtectedClientPlatforms = new(StringComparer.OrdinalIgnoreCase)
    {
        "ElectronDesktop",
        "FlutterAndroid" ,
        "FlutteriOS"
    };

    private readonly IUnitOfWork _unitOfWork;
    private readonly ICourseEnrollmentRepository _enrollmentRepository;
    private readonly IIdentityService _identityService;
    private readonly IJitsiTokenProvider _jitsiTokenProvider;
    private readonly INotificationService _notificationService;
    private readonly IAuditLogger _auditLogger;
    private readonly ILogger<LiveSessionService> _logger;

    public LiveSessionService(
        IUnitOfWork unitOfWork,
        ICourseEnrollmentRepository enrollmentRepository,
        IIdentityService identityService,
        IJitsiTokenProvider jitsiTokenProvider,
        INotificationService notificationService,
        IAuditLogger auditLogger,
        ILogger<LiveSessionService> logger)
    {
        _unitOfWork = unitOfWork;
        _enrollmentRepository = enrollmentRepository;
        _identityService = identityService;
        _jitsiTokenProvider = jitsiTokenProvider;
        _notificationService = notificationService;
        _auditLogger = auditLogger;
        _logger = logger;
    }

    public async Task<List<LiveSessionResponse>> GetSessionsAsync(Guid courseId, Guid userId, CancellationToken cancellationToken = default)
    {
        var course = await CourseHelper.GetCourseOrThrowAsync(_unitOfWork, courseId, cancellationToken);
        var enrollment = await CourseHelper.GetEnrollmentIfNotCreatorAsync(_enrollmentRepository, course, userId, cancellationToken);
        EnsureCourseAccess(course, userId, enrollment);

        var sessionRepo = _unitOfWork.Repository<LiveSession, Guid>();
        var sessions = await sessionRepo.GetAsync(s => s.CourseId == courseId, cancellationToken);
        var isInstructor = IsCreatorOrInstructor(course, userId, enrollment);

        var violationCounts = new Dictionary<Guid, int>();
        if (isInstructor && sessions.Count > 0)
        {
            var sessionIds = sessions.Select(s => s.Id).ToList();
            var violationRepo = _unitOfWork.Repository<LiveSessionViolation, Guid>();
            var violations = await violationRepo.GetAsync(v => sessionIds.Contains(v.LiveSessionId), cancellationToken);
            foreach (var group in violations.GroupBy(v => v.LiveSessionId))
            {
                violationCounts[group.Key] = group.Count();
            }
        }

        return sessions
            .OrderByDescending(s => s.Status == LiveSessionStatus.Live)
            .ThenByDescending(s => s.CreatedOn)
            .Select(s => MapToResponse(s, violationCounts.TryGetValue(s.Id, out var count) ? count : 0))
            .ToList();
    }

    public async Task<LiveSessionResponse> CreateSessionAsync(Guid courseId, Guid userId, CreateLiveSessionRequest request, CancellationToken cancellationToken = default)
    {
        var course = await CourseHelper.GetCourseOrThrowAsync(_unitOfWork, courseId, cancellationToken);
        var enrollment = await CourseHelper.GetEnrollmentIfNotCreatorAsync(_enrollmentRepository, course, userId, cancellationToken);
        CourseHelper.EnsureCreatorOrInstructorAccess(course, userId, enrollment);

        var roomName = GenerateRoomName(courseId);
        var session = LiveSession.Create(
            courseId,
            userId,
            request.Title,
            roomName,
            request.Description,
            request.ScheduledAt,
            request.IsStrictProtected,
            request.EnableWatermark,
            request.StartImmediately);

        var sessionRepo = _unitOfWork.Repository<LiveSession, Guid>();
        await sessionRepo.AddAsync(session, cancellationToken);
        await _unitOfWork.SaveChangesAsync(cancellationToken);

        var userName = await GetDisplayNameAsync(userId, cancellationToken);
        await _auditLogger.RecordAuditLogAsync(
            userId,
            userName,
            AuditAction.Create,
            AuditEntityType.Session,
            session.Id.ToString(),
            $"Created live session '{session.Title}' in course '{course.CourseName}' (StrictProtected={session.IsStrictProtected})",
            cancellationToken: cancellationToken);

        return MapToResponse(session, 0);
    }

    public async Task<LiveSessionResponse> StartSessionAsync(Guid courseId, Guid userId, Guid sessionId, CancellationToken cancellationToken = default)
    {
        var course = await CourseHelper.GetCourseOrThrowAsync(_unitOfWork, courseId, cancellationToken);
        var enrollment = await CourseHelper.GetEnrollmentIfNotCreatorAsync(_enrollmentRepository, course, userId, cancellationToken);
        CourseHelper.EnsureCreatorOrInstructorAccess(course, userId, enrollment);

        var sessionRepo = _unitOfWork.Repository<LiveSession, Guid>();
        var session = await sessionRepo.GetByIdForUpdateAsync(sessionId, cancellationToken)
            ?? throw NotFoundException.ForEntity<LiveSession>(sessionId);

        if (session.CourseId != courseId)
            throw NotFoundException.ForEntity<LiveSession>(sessionId);

        session.Start();
        await _unitOfWork.SaveChangesAsync(cancellationToken);

        var count = await _unitOfWork.Repository<LiveSessionViolation, Guid>()
            .CountAsync(v => v.LiveSessionId == sessionId, cancellationToken);

        return MapToResponse(session, count);
    }

    public async Task<LiveSessionResponse> EndSessionAsync(Guid courseId, Guid userId, Guid sessionId, CancellationToken cancellationToken = default)
    {
        var course = await CourseHelper.GetCourseOrThrowAsync(_unitOfWork, courseId, cancellationToken);
        var enrollment = await CourseHelper.GetEnrollmentIfNotCreatorAsync(_enrollmentRepository, course, userId, cancellationToken);
        CourseHelper.EnsureCreatorOrInstructorAccess(course, userId, enrollment);

        var sessionRepo = _unitOfWork.Repository<LiveSession, Guid>();
        var session = await sessionRepo.GetByIdForUpdateAsync(sessionId, cancellationToken)
            ?? throw NotFoundException.ForEntity<LiveSession>(sessionId);

        if (session.CourseId != courseId)
            throw NotFoundException.ForEntity<LiveSession>(sessionId);

        session.End();
        await _unitOfWork.SaveChangesAsync(cancellationToken);

        var count = await _unitOfWork.Repository<LiveSessionViolation, Guid>()
            .CountAsync(v => v.LiveSessionId == sessionId, cancellationToken);

        return MapToResponse(session, count);
    }

    public async Task DeleteSessionAsync(Guid courseId, Guid userId, Guid sessionId, CancellationToken cancellationToken = default)
    {
        var course = await CourseHelper.GetCourseOrThrowAsync(_unitOfWork, courseId, cancellationToken);
        var enrollment = await CourseHelper.GetEnrollmentIfNotCreatorAsync(_enrollmentRepository, course, userId, cancellationToken);
        CourseHelper.EnsureCreatorOrInstructorAccess(course, userId, enrollment);

        var sessionRepo = _unitOfWork.Repository<LiveSession, Guid>();
        var session = await sessionRepo.GetByIdForUpdateAsync(sessionId, cancellationToken)
            ?? throw NotFoundException.ForEntity<LiveSession>(sessionId);

        if (session.CourseId != courseId)
            throw NotFoundException.ForEntity<LiveSession>(sessionId);

        session.MarkAsDeleted(userId.ToString());
        await _unitOfWork.SaveChangesAsync(cancellationToken);
    }

    public async Task<JoinLiveSessionResponse> JoinSessionAsync(
        Guid courseId,
        Guid userId,
        Guid sessionId,
        JoinLiveSessionRequest request,
        string? clientHeader,
        CancellationToken cancellationToken = default)
    {
        var course = await CourseHelper.GetCourseOrThrowAsync(_unitOfWork, courseId, cancellationToken);
        var enrollment = await CourseHelper.GetEnrollmentIfNotCreatorAsync(_enrollmentRepository, course, userId, cancellationToken);
        EnsureCourseAccess(course, userId, enrollment);

        var sessionRepo = _unitOfWork.Repository<LiveSession, Guid>();
        var session = await sessionRepo.GetByIdForUpdateAsync(sessionId, cancellationToken)
            ?? throw NotFoundException.ForEntity<LiveSession>(sessionId);

        if (session.CourseId != courseId)
            throw NotFoundException.ForEntity<LiveSession>(sessionId);

        var isModerator = IsCreatorOrInstructor(course, userId, enrollment);

        if (session.Status == LiveSessionStatus.Ended)
            throw new BusinessRuleException("SessionEnded", "This live session has already ended.");

        if (!isModerator && session.Status != LiveSessionStatus.Live)
            throw new BusinessRuleException("SessionNotLive", "This live session has not started yet. Please wait for your instructor.");

        if (isModerator && session.Status == LiveSessionStatus.Scheduled)
        {
            session.Start();
            await _unitOfWork.SaveChangesAsync(cancellationToken);
        }

        var profile = await _identityService.GetUserProfileAsync(userId, cancellationToken);
        var displayName = $"{profile.FirstName} {profile.LastName}".Trim();
        if (string.IsNullOrWhiteSpace(displayName))
            displayName = profile.Email;

        var effectiveClient = !string.IsNullOrWhiteSpace(clientHeader)
            ? clientHeader.Trim()
            : (request?.ClientPlatform?.Trim() ?? "Web");

        if (session.IsStrictProtected && !isModerator)
        {
            var isHeaderTrusted = !string.IsNullOrWhiteSpace(clientHeader) && ProtectedClientPlatforms.Contains(clientHeader.Trim());
            var isBodyTrusted = !string.IsNullOrWhiteSpace(request?.ClientPlatform) && ProtectedClientPlatforms.Contains(request.ClientPlatform.Trim());

            if (!isHeaderTrusted || !isBodyTrusted)
            {
                var violation = LiveSessionViolation.Create(
                    session.Id,
                    userId,
                    displayName,
                    enrollment?.StudentIdInCourse,
                    LiveSessionViolationType.UnauthorizedClient,
                    $"Attempted to join strict anti-recording session from unsupported client ({effectiveClient}).",
                    effectiveClient);

                await _unitOfWork.Repository<LiveSessionViolation, Guid>().AddAsync(violation, cancellationToken);
                await _unitOfWork.SaveChangesAsync(cancellationToken);

                throw new ForbiddenException(
                    "This session has Strict Anti-Recording Mode enabled. Please join using the Greyboard Desktop App (blocks OBS/screen recorders) or the Greyboard Flutter Mobile App.");
            }
        }

        var formattedRoom = _jitsiTokenProvider.FormatRoomName(session.RoomName);
        var jwt = _jitsiTokenProvider.GenerateJwtIfConfigured(
            userId,
            displayName,
            profile.Email,
            session.RoomName,
            isModerator,
            session.AllowStudentRecording);

        var studentIdPart = !string.IsNullOrWhiteSpace(enrollment?.StudentIdInCourse)
            ? $" • ID: {enrollment.StudentIdInCourse}"
            : string.Empty;

        return new JoinLiveSessionResponse
        {
            SessionId = session.Id,
            Title = session.Title,
            JitsiDomain = _jitsiTokenProvider.GetJitsiDomain(),
            RoomName = formattedRoom,
            Jwt = jwt,
            IsModerator = isModerator,
            DisplayName = displayName,
            Email = profile.Email,
            StudentIdInCourse = enrollment?.StudentIdInCourse,
            IsStrictProtected = session.IsStrictProtected,
            EnableWatermark = session.EnableWatermark && !isModerator,
            AllowStudentRecording = session.AllowStudentRecording || isModerator,
            WatermarkText = $"{displayName}{studentIdPart} • {profile.Email}"
        };
    }

    public async Task ReportViolationAsync(
        Guid courseId,
        Guid userId,
        Guid sessionId,
        ReportLiveSessionViolationRequest request,
        CancellationToken cancellationToken = default)
    {
        var course = await CourseHelper.GetCourseOrThrowAsync(_unitOfWork, courseId, cancellationToken);
        var enrollment = await CourseHelper.GetEnrollmentIfNotCreatorAsync(_enrollmentRepository, course, userId, cancellationToken);
        EnsureCourseAccess(course, userId, enrollment);

        if (IsCreatorOrInstructor(course, userId, enrollment))
            return;

        var sessionRepo = _unitOfWork.Repository<LiveSession, Guid>();
        var session = await sessionRepo.GetByIdAsync(sessionId, cancellationToken)
            ?? throw NotFoundException.ForEntity<LiveSession>(sessionId);

        if (session.CourseId != courseId)
            throw NotFoundException.ForEntity<LiveSession>(sessionId);

        if (!Enum.TryParse<LiveSessionViolationType>(request.ViolationType, ignoreCase: true, out var violationType))
            violationType = LiveSessionViolationType.ScreenCaptureAttempt;

        var displayName = await GetDisplayNameAsync(userId, cancellationToken);
        var details = string.IsNullOrWhiteSpace(request.Details)
            ? $"Violation '{violationType}' reported."
            : request.Details.Trim();

        var violation = LiveSessionViolation.Create(
            session.Id,
            userId,
            displayName,
            enrollment?.StudentIdInCourse,
            violationType,
            details,
            request.ClientPlatform);

        await _unitOfWork.Repository<LiveSessionViolation, Guid>().AddAsync(violation, cancellationToken);
        await _unitOfWork.SaveChangesAsync(cancellationToken);

        _logger.LogWarning(
            "Live session security violation logged. Session={SessionId}, User={UserId}, Type={ViolationType}, Platform={Platform}",
            sessionId, userId, violationType, violation.ClientPlatform);

        try
        {
            await _notificationService.CreateNotificationsForInstructorsAsync(
                courseId,
                NotificationType.NewAnnouncement,
                $"Live Session Alert: {session.Title}",
                $"{displayName} triggered {violationType} ({details}) on {violation.ClientPlatform}.",
                null,
                cancellationToken);
        }
        catch (Exception ex)
        {
            _logger.LogWarning(ex, "Failed to notify instructors about live session violation {ViolationId}", violation.Id);
        }
    }

    public async Task<List<LiveSessionViolationResponse>> GetViolationsAsync(Guid courseId, Guid userId, Guid sessionId, CancellationToken cancellationToken = default)
    {
        var course = await CourseHelper.GetCourseOrThrowAsync(_unitOfWork, courseId, cancellationToken);
        var enrollment = await CourseHelper.GetEnrollmentIfNotCreatorAsync(_enrollmentRepository, course, userId, cancellationToken);
        CourseHelper.EnsureCreatorOrInstructorAccess(course, userId, enrollment);

        var session = await _unitOfWork.Repository<LiveSession, Guid>().GetByIdAsync(sessionId, cancellationToken)
            ?? throw NotFoundException.ForEntity<LiveSession>(sessionId);

        if (session.CourseId != courseId)
            throw NotFoundException.ForEntity<LiveSession>(sessionId);

        var violations = await _unitOfWork.Repository<LiveSessionViolation, Guid>()
            .GetAsync(v => v.LiveSessionId == sessionId, cancellationToken);

        return violations
            .OrderByDescending(v => v.OccurredAt)
            .Select(v => new LiveSessionViolationResponse
            {
                Id = v.Id,
                LiveSessionId = v.LiveSessionId,
                UserId = v.UserId,
                UserFullName = v.UserFullName,
                StudentIdInCourse = v.StudentIdInCourse,
                ViolationType = v.ViolationType.ToString(),
                Details = v.Details,
                ClientPlatform = v.ClientPlatform,
                OccurredAt = v.OccurredAt
            })
            .ToList();
    }

    private static void EnsureCourseAccess(Course course, Guid userId, CourseEnrollment? enrollment)
    {
        if (course.CreatorId == userId)
            return;

        if (enrollment is null || enrollment.EnrollmentStatus != EnrollmentStatus.Accepted || enrollment.IsDeleted)
            throw new ForbiddenException("You must be an accepted member of this course to access live sessions.");
    }

    private static bool IsCreatorOrInstructor(Course course, Guid userId, CourseEnrollment? enrollment)
    {
        if (course.CreatorId == userId)
            return true;

        return enrollment is not null &&
               enrollment.EnrollmentStatus == EnrollmentStatus.Accepted &&
               !enrollment.IsDeleted &&
               enrollment.Role == CourseRole.Instructor;
    }

    private static string GenerateRoomName(Guid courseId)
    {
        var courseShort = courseId.ToString("N")[..8];
        var randomBytes = RandomNumberGenerator.GetBytes(8);
        var randomHex = Convert.ToHexString(randomBytes).ToLowerInvariant();
        return $"Greyboard-{courseShort}-{randomHex}";
    }

    private async Task<string> GetDisplayNameAsync(Guid userId, CancellationToken cancellationToken)
    {
        try
        {
            var profile = await _identityService.GetUserProfileAsync(userId, cancellationToken);
            var full = $"{profile.FirstName} {profile.LastName}".Trim();
            return string.IsNullOrWhiteSpace(full) ? profile.Email : full;
        }
        catch
        {
            return "Unknown User";
        }
    }

    private static LiveSessionResponse MapToResponse(LiveSession session, int violationCount)
    {
        return new LiveSessionResponse
        {
            Id = session.Id,
            CourseId = session.CourseId,
            Title = session.Title,
            Description = session.Description,
            RoomName = session.RoomName,
            Status = session.Status.ToString(),
            ScheduledAt = session.ScheduledAt,
            StartedAt = session.StartedAt,
            EndedAt = session.EndedAt,
            IsStrictProtected = session.IsStrictProtected,
            EnableWatermark = session.EnableWatermark,
            AllowStudentRecording = session.AllowStudentRecording,
            ViolationCount = violationCount,
            CreatedOn = session.CreatedOn
        };
    }
}
