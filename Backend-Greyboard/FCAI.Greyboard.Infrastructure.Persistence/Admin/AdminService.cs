using Greyboard.Application.Abstractions.Admin.DTOs;
using Greyboard.Application.Abstractions.Admin.Services;
using Greyboard.Application.Abstractions.SharedKernel.DTOs;
using Greyboard.Application.SharedKernel.Exceptions;
using Greyboard.Domain.Entities.Admin;
using Greyboard.Domain.Entities.Admin.Enums;
using Greyboard.Domain.Entities.CourseManagement;
using Greyboard.Domain.Entities.CourseManagement.Enums;
using Greyboard.Domain.Entities.UserManagement;
using Greyboard.Domain.SharedKernel.Interfaces;
using Greyboard.Infrastructure.Persistence.Context;
using Greyboard.Infrastructure.Persistence.Identity;
using Greyboard.Infrastructure.SharedKernel.FileStorage;
using Microsoft.AspNetCore.Identity;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Logging;
using Microsoft.Extensions.Options;
using System.IO;
using Greyboard.Domain.Entities.Notifications;
using Greyboard.Domain.Entities.Notifications.Enums;

namespace Greyboard.Infrastructure.Persistence.Admin;

public class AdminService : IAdminService, IAuditLogger
{
    private readonly ApplicationDbContext _context;
    private readonly UserManager<ApplicationUser> _userManager;
    private readonly IUnitOfWork _unitOfWork;
    private readonly ILogger<AdminService> _logger;
    private readonly FileStorageSettings _fileStorageSettings;

    public AdminService(
        ApplicationDbContext context,
        UserManager<ApplicationUser> userManager,
        IUnitOfWork unitOfWork,
        ILogger<AdminService> logger,
        IOptions<FileStorageSettings> fileStorageSettings)
    {
        _context = context;
        _userManager = userManager;
        _unitOfWork = unitOfWork;
        _logger = logger;
        _fileStorageSettings = fileStorageSettings.Value;
    }

    // ════════════════════════════════════════════════════════════
    // DASHBOARD
    // ════════════════════════════════════════════════════════════

    public async Task<AdminDashboardResponse> GetDashboardAsync(CancellationToken cancellationToken = default)
    {
        var now = DateTime.UtcNow;
        var monthAgo = now.AddDays(-30);
        var weekAgo = now.AddDays(-7);

        var totalUsers = await _userManager.Users.CountAsync(cancellationToken);
        var activeSessions = await _context.UserSessions
            .CountAsync(s => s.SessionStatus == Domain.Entities.UserManagement.Enums.SessionStatus.Active && s.ExpiresAt > now, cancellationToken);

        var totalCourses = await _context.Courses.CountAsync(cancellationToken);
        var activeCourses = await _context.Courses
            .CountAsync(c => c.Status == Domain.Entities.CourseManagement.Enums.CourseStatus.Active, cancellationToken);
        var archivedCourses = await _context.Courses
            .CountAsync(c => c.Status == Domain.Entities.CourseManagement.Enums.CourseStatus.Archived, cancellationToken);

        var totalEnrollments = await _context.CourseEnrollments.CountAsync(cancellationToken);
        var pendingEnrollments = await _context.CourseEnrollments
            .CountAsync(e => e.EnrollmentStatus == Domain.Entities.CourseManagement.Enums.EnrollmentStatus.Pending, cancellationToken);

        var totalAssignments = await _context.Assignments.CountAsync(cancellationToken);
        var totalQuizzes = await _context.Quizzes.CountAsync(cancellationToken);

        var unverifiedEmails = await _userManager.Users
            .CountAsync(u => !u.EmailConfirmed, cancellationToken);
        var newUsersMonth = await _userManager.Users
            .CountAsync(u => u.CreatedOn >= monthAgo, cancellationToken);
        var newUsersWeek = await _userManager.Users
            .CountAsync(u => u.CreatedOn >= weekAgo, cancellationToken);

        var plagiarismReports = await _context.PlagiarismReports.CountAsync(cancellationToken);
        var cheatingReports = await _context.CheatingDetectionReports.CountAsync(cancellationToken);

        // Registration trend (last 30 days)
        var registrationTrend = await _userManager.Users
            .Where(u => u.CreatedOn >= monthAgo)
            .GroupBy(u => u.CreatedOn.Date)
            .Select(g => new TrendDataPoint { Date = g.Key, Count = g.Count() })
            .OrderBy(t => t.Date)
            .ToListAsync(cancellationToken);

        // Course creation trend (last 30 days)
        var courseCreationTrend = await _context.Courses
            .Where(c => c.CreatedOn >= monthAgo)
            .GroupBy(c => c.CreatedOn.Date)
            .Select(g => new TrendDataPoint { Date = g.Key, Count = g.Count() })
            .OrderBy(t => t.Date)
            .ToListAsync(cancellationToken);

        // Top 10 courses by enrollment
        var topCourses = await (
            from c in _context.Courses
            join u in _userManager.Users on c.CreatorId equals u.Id
            orderby c.NumberOfStudentsEnrolled descending
            select new TopCourseResponse
            {
                CourseId = c.Id,
                CourseName = c.CourseName,
                CourseCode = c.CourseCode,
                CreatorName = u.FirstName + " " + u.LastName,
                EnrollmentCount = c.NumberOfStudentsEnrolled
            }
        ).Take(10).ToListAsync(cancellationToken);

        var storage = await GetStorageUsageAsync(cancellationToken);

        return new AdminDashboardResponse
        {
            TotalUsers = totalUsers,
            ActiveSessionsCount = activeSessions,
            TotalCourses = totalCourses,
            ActiveCourses = activeCourses,
            ArchivedCourses = archivedCourses,
            TotalEnrollments = totalEnrollments,
            PendingEnrollments = pendingEnrollments,
            TotalAssignments = totalAssignments,
            TotalQuizzes = totalQuizzes,
            UnverifiedEmailUsers = unverifiedEmails,
            NewUsersThisMonth = newUsersMonth,
            NewUsersThisWeek = newUsersWeek,
            StorageUsage = storage,
            UserRegistrationTrend = registrationTrend,
            CourseCreationTrend = courseCreationTrend,
            TopCoursesByEnrollment = topCourses,
            PlagiarismReportsCount = plagiarismReports,
            CheatingReportsCount = cheatingReports
        };
    }

    // ════════════════════════════════════════════════════════════
    // USER MANAGEMENT
    // ════════════════════════════════════════════════════════════

    public async Task<PaginatedResponse<AdminUserListItemResponse>> GetUsersAsync(AdminUserListRequest request, CancellationToken cancellationToken = default)
    {
        var query = _userManager.Users.AsNoTracking();

        // Search
        if (!string.IsNullOrWhiteSpace(request.Search))
        {
            var search = request.Search.ToLower();
            query = query.Where(u =>
                u.FirstName.ToLower().Contains(search) ||
                u.LastName.ToLower().Contains(search) ||
                u.Email!.ToLower().Contains(search));
        }

        // Filter by email verified
        if (request.EmailVerified.HasValue)
            query = query.Where(u => u.EmailConfirmed == request.EmailVerified.Value);

        // Filter by lockout
        if (request.IsLockedOut.HasValue)
        {
            var now = DateTimeOffset.UtcNow;
            query = request.IsLockedOut.Value
                ? query.Where(u => u.LockoutEnd != null && u.LockoutEnd > now)
                : query.Where(u => u.LockoutEnd == null || u.LockoutEnd <= now);
        }

        if (!string.IsNullOrWhiteSpace(request.Role))
        {
            var normalizedRole = request.Role.Trim().ToUpperInvariant();
            var usersInRole = _context.Roles
                .Where(r => r.NormalizedName == normalizedRole)
                .Join(_context.UserRoles,
                    role => role.Id,
                    userRole => userRole.RoleId,
                    (_, userRole) => userRole.UserId);

            query = query.Where(u => usersInRole.Contains(u.Id));
        }

        var totalCount = await query.CountAsync(cancellationToken);

        // Sort
        query = request.SortBy?.ToLower() switch
        {
            "name" => request.SortDescending ? query.OrderByDescending(u => u.FirstName) : query.OrderBy(u => u.FirstName),
            "email" => request.SortDescending ? query.OrderByDescending(u => u.Email) : query.OrderBy(u => u.Email),
            "createdon" => request.SortDescending ? query.OrderByDescending(u => u.CreatedOn) : query.OrderBy(u => u.CreatedOn),
            _ => query.OrderByDescending(u => u.CreatedOn)
        };

        var users = await query
            .Skip((request.PageIndex - 1) * request.PageSize)
            .Take(request.PageSize)
            .ToListAsync(cancellationToken);

        var items = new List<AdminUserListItemResponse>();
        foreach (var user in users)
        {
            var roles = await _userManager.GetRolesAsync(user);

            var lastLogin = await _context.UserSessions
                .Where(s => s.UserId == user.Id)
                .OrderByDescending(s => s.CreatedOn)
                .Select(s => (DateTime?)s.CreatedOn)
                .FirstOrDefaultAsync(cancellationToken);

            var activeSessionsCount = await _context.UserSessions
                .CountAsync(s => s.UserId == user.Id
                    && s.SessionStatus == Domain.Entities.UserManagement.Enums.SessionStatus.Active
                    && s.ExpiresAt > DateTime.UtcNow, cancellationToken);

            var coursesCreated = await _context.Courses.CountAsync(c => c.CreatorId == user.Id, cancellationToken);
            var coursesEnrolled = await _context.CourseEnrollments
                .CountAsync(e => e.UserId == user.Id
                    && e.EnrollmentStatus == Domain.Entities.CourseManagement.Enums.EnrollmentStatus.Accepted, cancellationToken);

            items.Add(new AdminUserListItemResponse
            {
                Id = user.Id,
                FirstName = user.FirstName,
                LastName = user.LastName,
                Email = user.Email ?? string.Empty,
                Title = user.Title,
                Country = user.Country,
                PictureUrl = user.PictureUrl,
                EmailConfirmed = user.EmailConfirmed,
                IsLockedOut = user.LockoutEnd != null && user.LockoutEnd > DateTimeOffset.UtcNow,
                Roles = roles.ToList(),
                CreatedOn = user.CreatedOn,
                LastLoginAt = lastLogin,
                ActiveSessionsCount = activeSessionsCount,
                CoursesCreatedCount = coursesCreated,
                CoursesEnrolledCount = coursesEnrolled
            });
        }

        return PaginatedResponse<AdminUserListItemResponse>.Create(items.AsReadOnly(), request.PageIndex, request.PageSize, totalCount);
    }

    public async Task<AdminUserDetailResponse> GetUserDetailAsync(Guid userId, CancellationToken cancellationToken = default)
    {
        var user = await _userManager.FindByIdAsync(userId.ToString())
            ?? throw NotFoundException.ForEntity<ApplicationUser>(userId);

        var roles = await _userManager.GetRolesAsync(user);
        var now = DateTime.UtcNow;

        var activeSessions = await _context.UserSessions
            .Where(s => s.UserId == userId
                && s.SessionStatus == Domain.Entities.UserManagement.Enums.SessionStatus.Active
                && s.ExpiresAt > now)
            .Select(s => new AdminUserSessionResponse
            {
                SessionId = s.Id,
                DeviceOs = s.DeviceOs,
                DeviceType = s.DeviceType,
                BrowserName = s.BrowserName,
                BrowserVersion = s.BrowserVersion,
                IpAddress = s.IpAddress,
                LocationCountry = s.LocationCountry,
                LocationCity = s.LocationCity,
                CreatedOn = s.CreatedOn,
                ExpiresAt = s.ExpiresAt,
                Status = s.SessionStatus.ToString()
            })
            .ToListAsync(cancellationToken);

        var lastLogin = await _context.UserSessions
            .Where(s => s.UserId == userId)
            .OrderByDescending(s => s.CreatedOn)
            .Select(s => (DateTime?)s.CreatedOn)
            .FirstOrDefaultAsync(cancellationToken);

        var coursesCreated = await _context.Courses.CountAsync(c => c.CreatorId == userId, cancellationToken);
        var coursesEnrolled = await _context.CourseEnrollments
            .CountAsync(e => e.UserId == userId
                && e.EnrollmentStatus == Domain.Entities.CourseManagement.Enums.EnrollmentStatus.Accepted, cancellationToken);

        return new AdminUserDetailResponse
        {
            Id = user.Id,
            FirstName = user.FirstName,
            LastName = user.LastName,
            Email = user.Email ?? string.Empty,
            Title = user.Title,
            Country = user.Country,
            PictureUrl = user.PictureUrl,
            DateOfBirth = user.DateOfBirth,
            EmailConfirmed = user.EmailConfirmed,
            IsLockedOut = user.LockoutEnd != null && user.LockoutEnd > DateTimeOffset.UtcNow,
            Roles = roles.ToList(),
            CreatedOn = user.CreatedOn,
            LastModifiedOn = user.LastModifiedOn,
            LastLoginAt = lastLogin,
            ActiveSessionsCount = activeSessions.Count,
            FailedAccessCount = user.AccessFailedCount,
            LockoutEnd = user.LockoutEnd?.UtcDateTime,
            CoursesCreatedCount = coursesCreated,
            CoursesEnrolledCount = coursesEnrolled,
            ActiveSessions = activeSessions
        };
    }

    public async Task<AdminUserListItemResponse> CreateUserAsync(Guid adminId, AdminCreateUserRequest request, CancellationToken cancellationToken = default)
    {
        var existingUser = await _userManager.FindByEmailAsync(request.Email);
        if (existingUser != null)
            throw new ConflictException($"A user with email '{request.Email}' already exists.");

        var user = new ApplicationUser
        {
            FirstName = request.FirstName,
            LastName = request.LastName,
            Email = request.Email,
            UserName = request.Email,
            Title = request.Title,
            EmailConfirmed = true, // Admin-created users skip email verification
            CreatedOn = DateTime.UtcNow
        };

        var result = await _userManager.CreateAsync(user, request.Password);
        if (!result.Succeeded)
            throw new BadRequestException(string.Join("; ", result.Errors.Select(e => e.Description)));

        await _userManager.AddToRoleAsync(user, request.Role);

        await RecordAuditLogAsync(adminId, "Admin", AuditAction.Create, AuditEntityType.User,
            user.Id.ToString(), $"Created user {user.Email} with role {request.Role}", cancellationToken: cancellationToken);

        return new AdminUserListItemResponse
        {
            Id = user.Id,
            FirstName = user.FirstName,
            LastName = user.LastName,
            Email = user.Email ?? string.Empty,
            Title = user.Title,
            EmailConfirmed = user.EmailConfirmed,
            Roles = [request.Role],
            CreatedOn = user.CreatedOn
        };
    }

    public async Task<AdminUserListItemResponse> UpdateUserAsync(Guid adminId, Guid userId, AdminUpdateUserRequest request, CancellationToken cancellationToken = default)
    {
        var user = await _userManager.FindByIdAsync(userId.ToString())
            ?? throw NotFoundException.ForEntity<ApplicationUser>(userId);

        user.FirstName = request.FirstName;
        user.LastName = request.LastName;
        user.Title = request.Title;
        user.Country = request.Country;
        user.LastModifiedOn = DateTime.UtcNow;

        var result = await _userManager.UpdateAsync(user);
        if (!result.Succeeded)
            throw new BadRequestException(string.Join("; ", result.Errors.Select(e => e.Description)));

        var roles = await _userManager.GetRolesAsync(user);

        await RecordAuditLogAsync(adminId, "Admin", AuditAction.Update, AuditEntityType.User,
            userId.ToString(), $"Updated user profile for {user.Email}", cancellationToken: cancellationToken);

        return new AdminUserListItemResponse
        {
            Id = user.Id,
            FirstName = user.FirstName,
            LastName = user.LastName,
            Email = user.Email ?? string.Empty,
            Title = user.Title,
            Country = user.Country,
            PictureUrl = user.PictureUrl,
            EmailConfirmed = user.EmailConfirmed,
            Roles = roles.ToList(),
            CreatedOn = user.CreatedOn
        };
    }

    public async Task ChangeUserRoleAsync(Guid adminId, Guid userId, AdminChangeUserRoleRequest request, CancellationToken cancellationToken = default)
    {
        var user = await _userManager.FindByIdAsync(userId.ToString())
            ?? throw NotFoundException.ForEntity<ApplicationUser>(userId);

        var currentRoles = await _userManager.GetRolesAsync(user);
        var oldRoles = string.Join(", ", currentRoles);

        if (currentRoles.Any())
            await _userManager.RemoveFromRolesAsync(user, currentRoles);

        var result = await _userManager.AddToRoleAsync(user, request.Role);
        if (!result.Succeeded)
            throw new BadRequestException(string.Join("; ", result.Errors.Select(e => e.Description)));

        await RecordAuditLogAsync(adminId, "Admin", AuditAction.RoleChange, AuditEntityType.User,
            userId.ToString(), $"Changed role for {user.Email} from [{oldRoles}] to [{request.Role}]", cancellationToken: cancellationToken);
    }

    public async Task DeactivateUserAsync(Guid adminId, Guid userId, CancellationToken cancellationToken = default)
    {
        var user = await _userManager.FindByIdAsync(userId.ToString())
            ?? throw NotFoundException.ForEntity<ApplicationUser>(userId);

        await EnsureIdentitySuccessAsync(_userManager.SetLockoutEnabledAsync(user, true));
        await EnsureIdentitySuccessAsync(_userManager.SetLockoutEndDateAsync(user, DateTimeOffset.UtcNow.AddYears(100)));
        await _userManager.UpdateSecurityStampAsync(user);

        // Revoke all active sessions
        await RevokeAllUserSessionsInternal(userId, cancellationToken);

        await RecordAuditLogAsync(adminId, "Admin", AuditAction.AccountDeactivate, AuditEntityType.User,
            userId.ToString(), $"Deactivated account for {user.Email}", cancellationToken: cancellationToken);
    }

    public async Task ReactivateUserAsync(Guid adminId, Guid userId, CancellationToken cancellationToken = default)
    {
        var user = await _userManager.FindByIdAsync(userId.ToString())
            ?? throw NotFoundException.ForEntity<ApplicationUser>(userId);

        await EnsureIdentitySuccessAsync(_userManager.SetLockoutEndDateAsync(user, null));
        await EnsureIdentitySuccessAsync(_userManager.ResetAccessFailedCountAsync(user));
        await _userManager.UpdateSecurityStampAsync(user);

        await RecordAuditLogAsync(adminId, "Admin", AuditAction.AccountReactivate, AuditEntityType.User,
            userId.ToString(), $"Reactivated account for {user.Email}", cancellationToken: cancellationToken);
    }

    public async Task DeleteUserAsync(Guid adminId, Guid userId, CancellationToken cancellationToken = default)
    {
        var user = await _userManager.FindByIdAsync(userId.ToString())
            ?? throw NotFoundException.ForEntity<ApplicationUser>(userId);

        // Revoke sessions first
        await RevokeAllUserSessionsInternal(userId, cancellationToken);

        var result = await _userManager.DeleteAsync(user);
        if (!result.Succeeded)
            throw new BadRequestException(string.Join("; ", result.Errors.Select(e => e.Description)));

        await RecordAuditLogAsync(adminId, "Admin", AuditAction.AccountDelete, AuditEntityType.User,
            userId.ToString(), $"Permanently deleted account for {user.Email}", cancellationToken: cancellationToken);
    }

    public async Task ForcePasswordResetAsync(Guid adminId, Guid userId, CancellationToken cancellationToken = default)
    {
        var user = await _userManager.FindByIdAsync(userId.ToString())
            ?? throw NotFoundException.ForEntity<ApplicationUser>(userId);

        var token = await _userManager.GeneratePasswordResetTokenAsync(user);

        // For now, log the token. In production this would send an email.
        _logger.LogInformation("Password reset token generated for user {UserId}: {Token}", userId, token);

        await RecordAuditLogAsync(adminId, "Admin", AuditAction.ForcePasswordReset, AuditEntityType.User,
            userId.ToString(), $"Forced password reset for {user.Email}", cancellationToken: cancellationToken);
    }

    public async Task RevokeSessionAsync(Guid adminId, Guid userId, Guid sessionId, CancellationToken cancellationToken = default)
    {
        var session = await _context.UserSessions
            .FirstOrDefaultAsync(s => s.Id == sessionId && s.UserId == userId, cancellationToken)
            ?? throw NotFoundException.ForEntity<UserSession>(sessionId);

        session.SessionStatus = Domain.Entities.UserManagement.Enums.SessionStatus.Revoked;
        session.LogoutAt = DateTime.UtcNow;
        session.LogoutReason = Domain.Entities.UserManagement.Enums.LogoutReason.AdminForced;

        await _context.SaveChangesAsync(cancellationToken);

        await RecordAuditLogAsync(adminId, "Admin", AuditAction.SessionRevoke, AuditEntityType.Session,
            sessionId.ToString(), $"Revoked session for user {userId}", cancellationToken: cancellationToken);
    }

    public async Task RevokeAllSessionsAsync(Guid adminId, Guid userId, CancellationToken cancellationToken = default)
    {
        _ = await _userManager.FindByIdAsync(userId.ToString())
            ?? throw NotFoundException.ForEntity<ApplicationUser>(userId);

        await RevokeAllUserSessionsInternal(userId, cancellationToken);

        await RecordAuditLogAsync(adminId, "Admin", AuditAction.SessionRevoke, AuditEntityType.Session,
            userId.ToString(), $"Revoked all sessions for user {userId}", cancellationToken: cancellationToken);
    }

    // ════════════════════════════════════════════════════════════
    // COURSE OVERSIGHT
    // ════════════════════════════════════════════════════════════

    public async Task<PaginatedResponse<AdminCourseListItemResponse>> GetCoursesAsync(AdminCourseListRequest request, CancellationToken cancellationToken = default)
    {
        var query = _context.Courses.AsNoTracking();

        if (!string.IsNullOrWhiteSpace(request.Search))
        {
            var search = request.Search.ToLower();
            query = query.Where(c =>
                c.CourseName.ToLower().Contains(search) ||
                (c.CourseCode != null && c.CourseCode.ToLower().Contains(search)) ||
                c.GeneratedCode.ToLower().Contains(search));
        }

        if (!string.IsNullOrWhiteSpace(request.Status) && Enum.TryParse<Domain.Entities.CourseManagement.Enums.CourseStatus>(request.Status, true, out var status))
            query = query.Where(c => c.Status == status);

        if (!string.IsNullOrWhiteSpace(request.Visibility) && Enum.TryParse<Domain.Entities.CourseManagement.Enums.CourseVisibility>(request.Visibility, true, out var visibility))
            query = query.Where(c => c.Visibility == visibility);

        if (request.CreatorId.HasValue)
            query = query.Where(c => c.CreatorId == request.CreatorId.Value);

        var totalCount = await query.CountAsync(cancellationToken);

        query = request.SortBy?.ToLower() switch
        {
            "name" => request.SortDescending ? query.OrderByDescending(c => c.CourseName) : query.OrderBy(c => c.CourseName),
            "enrollment" => request.SortDescending ? query.OrderByDescending(c => c.NumberOfStudentsEnrolled) : query.OrderBy(c => c.NumberOfStudentsEnrolled),
            "createdon" => request.SortDescending ? query.OrderByDescending(c => c.CreatedOn) : query.OrderBy(c => c.CreatedOn),
            _ => query.OrderByDescending(c => c.CreatedOn)
        };

        var courses = await query
            .Skip((request.PageIndex - 1) * request.PageSize)
            .Take(request.PageSize)
            .ToListAsync(cancellationToken);

        var items = new List<AdminCourseListItemResponse>();
        foreach (var course in courses)
        {
            var creator = await _userManager.FindByIdAsync(course.CreatorId.ToString());
            var pendingEnrollments = await _context.CourseEnrollments
                .CountAsync(e => e.CourseId == course.Id && e.EnrollmentStatus == Domain.Entities.CourseManagement.Enums.EnrollmentStatus.Pending, cancellationToken);
            var assignmentCount = await _context.Assignments.CountAsync(a => a.CourseId == course.Id, cancellationToken);
            var quizCount = await _context.Quizzes.CountAsync(q => q.CourseId == course.Id, cancellationToken);

            items.Add(new AdminCourseListItemResponse
            {
                Id = course.Id,
                CourseName = course.CourseName,
                CourseCode = course.CourseCode,
                GeneratedCode = course.GeneratedCode,
                CreatorName = creator != null ? $"{creator.FirstName} {creator.LastName}" : "Unknown",
                CreatorId = course.CreatorId,
                Status = course.Status.ToString(),
                Visibility = course.Visibility.ToString(),
                EnrollmentCount = course.NumberOfStudentsEnrolled,
                MaxStudents = course.MaxStudents,
                PendingEnrollments = pendingEnrollments,
                AssignmentCount = assignmentCount,
                QuizCount = quizCount,
                CreatedOn = course.CreatedOn
            });
        }

        return PaginatedResponse<AdminCourseListItemResponse>.Create(items.AsReadOnly(), request.PageIndex, request.PageSize, totalCount);
    }

    public async Task<AdminCourseDetailResponse> GetCourseDetailAsync(Guid courseId, CancellationToken cancellationToken = default)
    {
        var course = await _context.Courses
            .AsNoTracking()
            .FirstOrDefaultAsync(c => c.Id == courseId, cancellationToken)
            ?? throw NotFoundException.ForEntity<Course>(courseId);

        var creator = await _userManager.FindByIdAsync(course.CreatorId.ToString());

        var enrollmentCounts = await _context.CourseEnrollments
            .Where(e => e.CourseId == courseId)
            .GroupBy(e => e.EnrollmentStatus)
            .Select(g => new { Status = g.Key, Count = g.Count() })
            .ToListAsync(cancellationToken);

        var assignmentCount = await _context.Assignments.CountAsync(a => a.CourseId == courseId, cancellationToken);
        var quizCount = await _context.Quizzes.CountAsync(q => q.CourseId == courseId, cancellationToken);
        var moduleCount = await _context.MaterialModules.CountAsync(m => m.CourseId == courseId, cancellationToken);
        var announcementCount = await _context.Announcements.CountAsync(a => a.CourseId == courseId, cancellationToken);

        return new AdminCourseDetailResponse
        {
            Id = course.Id,
            CourseName = course.CourseName,
            CourseCode = course.CourseCode,
            GeneratedCode = course.GeneratedCode,
            CreatorName = creator != null ? $"{creator.FirstName} {creator.LastName}" : "Unknown",
            CreatorId = course.CreatorId,
            Status = course.Status.ToString(),
            Visibility = course.Visibility.ToString(),
            EnrollmentCount = course.NumberOfStudentsEnrolled,
            MaxStudents = course.MaxStudents,
            Description = course.Description,
            CoverImageUrl = course.CoverImageUrl,
            AllowWaitlist = course.AllowWaitlist,
            SpecifiedDomain = course.SpecifiedDomain,
            CoursePolicy = course.CoursePolicy,
            GradingPolicy = course.GradingPolicy,
            PendingEnrollments = enrollmentCounts
                .FirstOrDefault(e => e.Status == Domain.Entities.CourseManagement.Enums.EnrollmentStatus.Pending)?.Count ?? 0,
            AcceptedEnrollments = enrollmentCounts
                .FirstOrDefault(e => e.Status == Domain.Entities.CourseManagement.Enums.EnrollmentStatus.Accepted)?.Count ?? 0,
            RejectedEnrollments = enrollmentCounts
                .FirstOrDefault(e => e.Status == Domain.Entities.CourseManagement.Enums.EnrollmentStatus.Rejected)?.Count ?? 0,
            LeftEnrollments = enrollmentCounts
                .FirstOrDefault(e => e.Status == Domain.Entities.CourseManagement.Enums.EnrollmentStatus.Left)?.Count ?? 0,
            AssignmentCount = assignmentCount,
            QuizCount = quizCount,
            MaterialModuleCount = moduleCount,
            AnnouncementCount = announcementCount,
            CreatedOn = course.CreatedOn
        };
    }

    public async Task ForceArchiveCourseAsync(Guid adminId, Guid courseId, CancellationToken cancellationToken = default)
    {
        var course = await _unitOfWork.Repository<Course, Guid>().GetByIdForUpdateAsync(courseId, cancellationToken)
            ?? throw NotFoundException.ForEntity<Course>(courseId);

        course.Archive();
        await _unitOfWork.SaveChangesAsync(cancellationToken);

        await RecordAuditLogAsync(adminId, "Admin", AuditAction.CourseArchive, AuditEntityType.Course,
            courseId.ToString(), $"Force archived course '{course.CourseName}'", cancellationToken: cancellationToken);
    }

    public async Task ForceActivateCourseAsync(Guid adminId, Guid courseId, CancellationToken cancellationToken = default)
    {
        var course = await _unitOfWork.Repository<Course, Guid>().GetByIdForUpdateAsync(courseId, cancellationToken)
            ?? throw NotFoundException.ForEntity<Course>(courseId);

        course.Activate();
        await _unitOfWork.SaveChangesAsync(cancellationToken);

        await RecordAuditLogAsync(adminId, "Admin", AuditAction.CourseActivate, AuditEntityType.Course,
            courseId.ToString(), $"Force activated course '{course.CourseName}'", cancellationToken: cancellationToken);
    }

    public async Task TransferCourseOwnershipAsync(Guid adminId, Guid courseId, AdminTransferCourseRequest request, CancellationToken cancellationToken = default)
    {
        var newOwner = await _userManager.FindByIdAsync(request.NewOwnerId.ToString())
            ?? throw NotFoundException.ForEntity<ApplicationUser>(request.NewOwnerId);

        var course = await _context.Courses.FirstOrDefaultAsync(c => c.Id == courseId, cancellationToken)
            ?? throw NotFoundException.ForEntity<Course>(courseId);

        var oldOwnerId = course.CreatorId;

        course.TransferOwnership(request.NewOwnerId);
        await EnsureCourseInstructorEnrollmentAsync(courseId, request.NewOwnerId, adminId, cancellationToken);

        await _context.SaveChangesAsync(cancellationToken);

        await RecordAuditLogAsync(adminId, "Admin", AuditAction.CourseTransfer, AuditEntityType.Course,
            courseId.ToString(), $"Transferred course '{course.CourseName}' from {oldOwnerId} to {request.NewOwnerId}",
            oldValues: $"{{\"CreatorId\":\"{oldOwnerId}\"}}", newValues: $"{{\"CreatorId\":\"{request.NewOwnerId}\"}}",
            cancellationToken: cancellationToken);
    }

    public async Task DeleteCourseAsync(Guid adminId, Guid courseId, CancellationToken cancellationToken = default)
    {
        var course = await _unitOfWork.Repository<Course, Guid>().GetByIdForUpdateAsync(courseId, cancellationToken)
            ?? throw NotFoundException.ForEntity<Course>(courseId);

        course.MarkAsDeleted(adminId.ToString());
        await _unitOfWork.SaveChangesAsync(cancellationToken);

        await RecordAuditLogAsync(adminId, "Admin", AuditAction.CourseDelete, AuditEntityType.Course,
            courseId.ToString(), $"Deleted course '{course.CourseName}'", cancellationToken: cancellationToken);
    }

    // ════════════════════════════════════════════════════════════
    // AUDIT LOGS
    // ════════════════════════════════════════════════════════════

    public async Task<PaginatedResponse<AuditLogResponse>> GetAuditLogsAsync(AuditLogListRequest request, CancellationToken cancellationToken = default)
    {
        var query = _unitOfWork.Repository<AuditLog, Guid>().GetQueryable();

        if (request.UserId.HasValue)
            query = query.Where(l => l.PerformedByUserId == request.UserId.Value);

        if (request.Action.HasValue)
            query = query.Where(l => l.Action == request.Action.Value);

        if (request.EntityType.HasValue)
            query = query.Where(l => l.EntityType == request.EntityType.Value);

        if (request.FromDate.HasValue)
            query = query.Where(l => l.Timestamp >= request.FromDate.Value);

        if (request.ToDate.HasValue)
            query = query.Where(l => l.Timestamp <= request.ToDate.Value);

        if (!string.IsNullOrWhiteSpace(request.Search))
        {
            var search = request.Search.ToLower();
            query = query.Where(l =>
                l.PerformedByUserName.ToLower().Contains(search) ||
                (l.Description != null && l.Description.ToLower().Contains(search)));
        }

        var totalCount = await query.CountAsync(cancellationToken);

        var items = await query
            .OrderByDescending(l => l.Timestamp)
            .Skip((request.PageIndex - 1) * request.PageSize)
            .Take(request.PageSize)
            .Select(l => new AuditLogResponse
            {
                Id = l.Id,
                PerformedByUserId = l.PerformedByUserId,
                PerformedByUserName = l.PerformedByUserName,
                Action = l.Action.ToString(),
                EntityType = l.EntityType.ToString(),
                EntityId = l.EntityId,
                Description = l.Description,
                OldValues = l.OldValues,
                NewValues = l.NewValues,
                IpAddress = l.IpAddress,
                Timestamp = l.Timestamp
            })
            .ToListAsync(cancellationToken);

        return PaginatedResponse<AuditLogResponse>.Create(items.AsReadOnly(), request.PageIndex, request.PageSize, totalCount);
    }

    public async Task RecordAuditLogAsync(Guid performedByUserId, string performedByUserName,
        AuditAction action, AuditEntityType entityType,
        string? entityId = null, string? description = null, string? oldValues = null, string? newValues = null,
        string? ipAddress = null, CancellationToken cancellationToken = default)
    {
        var auditLog = AuditLog.Create(performedByUserId, performedByUserName, action, entityType,
            entityId, description, oldValues, newValues, ipAddress);

        await _unitOfWork.Repository<AuditLog, Guid>().AddAsync(auditLog, cancellationToken);
        await _unitOfWork.SaveChangesAsync(cancellationToken);
    }

    // ════════════════════════════════════════════════════════════
    // SYSTEM ANNOUNCEMENTS
    // ════════════════════════════════════════════════════════════

    public async Task<PaginatedResponse<SystemAnnouncementResponse>> GetSystemAnnouncementsAsync(int pageIndex = 1, int pageSize = 20, CancellationToken cancellationToken = default)
    {
        var repo = _unitOfWork.Repository<SystemAnnouncement, Guid>();
        var query = repo.GetQueryable();

        var totalCount = await query.CountAsync(cancellationToken);

        var items = await query
            .OrderByDescending(a => a.CreatedOn)
            .Skip((pageIndex - 1) * pageSize)
            .Take(pageSize)
            .ToListAsync(cancellationToken);

        var responses = new List<SystemAnnouncementResponse>();
        foreach (var a in items)
        {
            var creator = await _userManager.FindByIdAsync(a.CreatedByUserId.ToString());
            responses.Add(new SystemAnnouncementResponse
            {
                Id = a.Id,
                Title = a.Title,
                Content = a.Content,
                Priority = a.Priority.ToString(),
                Status = a.IsExpired ? SystemAnnouncementStatus.Expired.ToString() : a.Status.ToString(),
                TargetRole = a.TargetRole,
                CreatedByUserName = creator != null ? $"{creator.FirstName} {creator.LastName}" : "Unknown",
                PublishedAt = a.PublishedAt,
                ExpiresAt = a.ExpiresAt,
                CreatedOn = a.CreatedOn
            });
        }

        return PaginatedResponse<SystemAnnouncementResponse>.Create(responses.AsReadOnly(), pageIndex, pageSize, totalCount);
    }

    public async Task<SystemAnnouncementResponse> CreateSystemAnnouncementAsync(Guid adminId, CreateSystemAnnouncementRequest request, CancellationToken cancellationToken = default)
    {
        var announcement = SystemAnnouncement.Create(
            adminId, request.Title, request.Content, request.Priority, request.TargetRole, request.ExpiresAt);

        await _unitOfWork.Repository<SystemAnnouncement, Guid>().AddAsync(announcement, cancellationToken);
        
        List<Guid> userIds = new List<Guid>();
        
        if (string.IsNullOrWhiteSpace(request.TargetRole) || request.TargetRole.Equals("AllUsers", StringComparison.OrdinalIgnoreCase))
        {
            userIds = await _context.Users.Select(u => u.Id).ToListAsync(cancellationToken);
        }
        else
        {
            var role = await _context.Roles.FirstOrDefaultAsync(r => r.NormalizedName == request.TargetRole.ToUpper(), cancellationToken);
            if (role != null)
            {
                userIds = await _context.UserRoles
                    .Where(ur => ur.RoleId == role.Id)
                    .Select(ur => ur.UserId)
                    .ToListAsync(cancellationToken);
            }
        }
        
        if (userIds.Any())
        {
            var notifications = userIds.Select(userId => Notification.Create(
                userId,
                Guid.Empty,
                "System",
                NotificationType.SystemAnnouncement,
                request.Title,
                request.Content,
                announcement.Id
            )).ToList();
            
            await _context.Notifications.AddRangeAsync(notifications, cancellationToken);
        }

        await _unitOfWork.SaveChangesAsync(cancellationToken);

        await RecordAuditLogAsync(adminId, "Admin", AuditAction.SystemAnnouncementCreate, AuditEntityType.SystemAnnouncement,
            announcement.Id.ToString(), $"Created system announcement: '{request.Title}'", cancellationToken: cancellationToken);

        var creator = await _userManager.FindByIdAsync(adminId.ToString());
        return new SystemAnnouncementResponse
        {
            Id = announcement.Id,
            Title = announcement.Title,
            Content = announcement.Content,
            Priority = announcement.Priority.ToString(),
            Status = announcement.Status.ToString(),
            TargetRole = announcement.TargetRole,
            CreatedByUserName = creator != null ? $"{creator.FirstName} {creator.LastName}" : "Admin",
            PublishedAt = announcement.PublishedAt,
            ExpiresAt = announcement.ExpiresAt,
            CreatedOn = announcement.CreatedOn
        };
    }

    public async Task<SystemAnnouncementResponse> UpdateSystemAnnouncementAsync(Guid adminId, Guid announcementId, UpdateSystemAnnouncementRequest request, CancellationToken cancellationToken = default)
    {
        var announcement = await _unitOfWork.Repository<SystemAnnouncement, Guid>().GetByIdForUpdateAsync(announcementId, cancellationToken)
            ?? throw NotFoundException.ForEntity<SystemAnnouncement>(announcementId);

        announcement.Update(request.Title, request.Content, request.Priority, request.TargetRole, request.ExpiresAt);
        await _unitOfWork.SaveChangesAsync(cancellationToken);

        await RecordAuditLogAsync(adminId, "Admin", AuditAction.SystemAnnouncementUpdate, AuditEntityType.SystemAnnouncement,
            announcementId.ToString(), $"Updated system announcement: '{request.Title}'", cancellationToken: cancellationToken);

        var creator = await _userManager.FindByIdAsync(announcement.CreatedByUserId.ToString());
        return new SystemAnnouncementResponse
        {
            Id = announcement.Id,
            Title = announcement.Title,
            Content = announcement.Content,
            Priority = announcement.Priority.ToString(),
            Status = announcement.IsExpired ? SystemAnnouncementStatus.Expired.ToString() : announcement.Status.ToString(),
            TargetRole = announcement.TargetRole,
            CreatedByUserName = creator != null ? $"{creator.FirstName} {creator.LastName}" : "Admin",
            PublishedAt = announcement.PublishedAt,
            ExpiresAt = announcement.ExpiresAt,
            CreatedOn = announcement.CreatedOn
        };
    }

    public async Task DeleteSystemAnnouncementAsync(Guid adminId, Guid announcementId, CancellationToken cancellationToken = default)
    {
        var announcement = await _unitOfWork.Repository<SystemAnnouncement, Guid>().GetByIdForUpdateAsync(announcementId, cancellationToken)
            ?? throw NotFoundException.ForEntity<SystemAnnouncement>(announcementId);

        announcement.MarkAsDeleted(adminId.ToString());
        await _unitOfWork.SaveChangesAsync(cancellationToken);

        await RecordAuditLogAsync(adminId, "Admin", AuditAction.SystemAnnouncementDelete, AuditEntityType.SystemAnnouncement,
            announcementId.ToString(), $"Deleted system announcement: '{announcement.Title}'", cancellationToken: cancellationToken);
    }

    public async Task<List<ActiveSystemAnnouncementResponse>> GetActiveAnnouncementsAsync(string? userRole = null, CancellationToken cancellationToken = default)
    {
        var now = DateTime.UtcNow;
        var query = _unitOfWork.Repository<SystemAnnouncement, Guid>().GetQueryable()
            .Where(a => a.Status == SystemAnnouncementStatus.Published
                && (a.ExpiresAt == null || a.ExpiresAt > now));

        if (!string.IsNullOrWhiteSpace(userRole))
            query = query.Where(a => a.TargetRole == null || a.TargetRole == userRole);
        else
            query = query.Where(a => a.TargetRole == null);

        return await query
            .OrderByDescending(a => a.Priority)
            .ThenByDescending(a => a.PublishedAt)
            .Select(a => new ActiveSystemAnnouncementResponse
            {
                Id = a.Id,
                Title = a.Title,
                Content = a.Content,
                Priority = a.Priority.ToString(),
                PublishedAt = a.PublishedAt,
                ExpiresAt = a.ExpiresAt
            })
            .ToListAsync(cancellationToken);
    }

    // ════════════════════════════════════════════════════════════
    // STORAGE
    // ════════════════════════════════════════════════════════════

    public Task<StorageUsageResponse> GetStorageUsageAsync(CancellationToken cancellationToken = default)
    {
        var basePath = ResolveStorageBasePath();
        var response = new StorageUsageResponse();

        if (Directory.Exists(basePath))
        {
            foreach (var file in EnumerateFilesSafely(basePath))
            {
                var relativePath = Path.GetRelativePath(basePath, file.FullName)
                    .Replace(Path.DirectorySeparatorChar, '/')
                    .Replace(Path.AltDirectorySeparatorChar, '/')
                    .ToLowerInvariant();

                if (relativePath.StartsWith("temp/"))
                    response.TempBytes += file.Length;
                else if (relativePath.StartsWith("profile-pictures/"))
                    response.ProfilePicturesBytes += file.Length;
                else if (relativePath.StartsWith("course-materials/") || relativePath.Contains("/materials/"))
                    response.CourseMaterialsBytes += file.Length;
                else if (relativePath.StartsWith("submissions/") || relativePath.Contains("/submissions/"))
                    response.SubmissionsBytes += file.Length;
                else if (relativePath.StartsWith("assignments/") || IsAssignmentAttachmentPath(relativePath))
                    response.AssignmentsBytes += file.Length;
                else
                    response.AttachmentsBytes += file.Length;
            }

            response.TotalBytes = response.ProfilePicturesBytes + response.CourseMaterialsBytes
                + response.AssignmentsBytes + response.SubmissionsBytes
                + response.AttachmentsBytes + response.TempBytes;
        }

        response.TotalFormatted = FormatBytes(response.TotalBytes);
        return Task.FromResult(response);
    }

    // ════════════════════════════════════════════════════════════
    // PRIVATE HELPERS
    // ════════════════════════════════════════════════════════════

    private async Task RevokeAllUserSessionsInternal(Guid userId, CancellationToken cancellationToken)
    {
        var activeSessions = await _context.UserSessions
            .Where(s => s.UserId == userId
                && s.SessionStatus == Domain.Entities.UserManagement.Enums.SessionStatus.Active)
            .ToListAsync(cancellationToken);

        foreach (var session in activeSessions)
        {
            session.SessionStatus = Domain.Entities.UserManagement.Enums.SessionStatus.Revoked;
            session.LogoutAt = DateTime.UtcNow;
            session.LogoutReason = Domain.Entities.UserManagement.Enums.LogoutReason.AdminForced;
        }

        await _context.SaveChangesAsync(cancellationToken);
    }

    private static long GetDirectorySize(string path)
    {
        if (!Directory.Exists(path)) return 0;
        return new DirectoryInfo(path).EnumerateFiles("*", SearchOption.AllDirectories).Sum(f => f.Length);
    }

    private string ResolveStorageBasePath()
    {
        var configuredPath = string.IsNullOrWhiteSpace(_fileStorageSettings.BasePath)
            ? Path.Combine("wwwroot", "uploads")
            : _fileStorageSettings.BasePath;

        return Path.IsPathRooted(configuredPath)
            ? configuredPath
            : Path.GetFullPath(Path.Combine(Directory.GetCurrentDirectory(), configuredPath));
    }

    private static IEnumerable<FileInfo> EnumerateFilesSafely(string path)
    {
        try
        {
            return new DirectoryInfo(path).EnumerateFiles("*", SearchOption.AllDirectories);
        }
        catch
        {
            return [];
        }
    }

    private static bool IsAssignmentAttachmentPath(string relativePath)
    {
        var segments = relativePath.Split('/', StringSplitOptions.RemoveEmptyEntries);
        var assignmentsIndex = Array.IndexOf(segments, "assignments");

        return assignmentsIndex >= 0 &&
            segments.Length > assignmentsIndex + 2 &&
            segments[assignmentsIndex + 2] == "attachments";
    }

    private static async Task EnsureIdentitySuccessAsync(Task<IdentityResult> task)
    {
        var result = await task;
        if (!result.Succeeded)
            throw new BadRequestException(string.Join("; ", result.Errors.Select(e => e.Description)));
    }

    private async Task EnsureCourseInstructorEnrollmentAsync(
        Guid courseId,
        Guid userId,
        Guid assignedById,
        CancellationToken cancellationToken)
    {
        var enrollment = await _context.CourseEnrollments
            .IgnoreQueryFilters()
            .FirstOrDefaultAsync(e => e.CourseId == courseId && e.UserId == userId, cancellationToken);

        if (enrollment is null)
        {
            await _context.CourseEnrollments.AddAsync(
                CourseEnrollment.CreateInstructorAssignment(courseId, userId, assignedById),
                cancellationToken);
            return;
        }

        if (enrollment.IsDeleted)
            enrollment.Restore();

        enrollment.PromoteToInstructor();
        enrollment.Accept(assignedById);
    }

    private static string FormatBytes(long bytes)
    {
        string[] sizes = { "B", "KB", "MB", "GB", "TB" };
        double len = bytes;
        int order = 0;
        while (len >= 1024 && order < sizes.Length - 1)
        {
            order++;
            len /= 1024;
        }
        return $"{len:0.##} {sizes[order]}";
    }
}
