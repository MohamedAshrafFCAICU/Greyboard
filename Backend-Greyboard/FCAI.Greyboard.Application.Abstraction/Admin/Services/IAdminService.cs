using Greyboard.Application.Abstractions.Admin.DTOs;
using Greyboard.Application.Abstractions.SharedKernel.DTOs;

namespace Greyboard.Application.Abstractions.Admin.Services;

public interface IAdminService
{
    // ─── Dashboard ──────────────────────────────────────────────
    Task<AdminDashboardResponse> GetDashboardAsync(CancellationToken cancellationToken = default);

    // ─── User Management ────────────────────────────────────────
    Task<PaginatedResponse<AdminUserListItemResponse>> GetUsersAsync(AdminUserListRequest request, CancellationToken cancellationToken = default);
    Task<AdminUserDetailResponse> GetUserDetailAsync(Guid userId, CancellationToken cancellationToken = default);
    Task<AdminUserListItemResponse> CreateUserAsync(Guid adminId, AdminCreateUserRequest request, CancellationToken cancellationToken = default);
    Task<AdminUserListItemResponse> UpdateUserAsync(Guid adminId, Guid userId, AdminUpdateUserRequest request, CancellationToken cancellationToken = default);
    Task ChangeUserRoleAsync(Guid adminId, Guid userId, AdminChangeUserRoleRequest request, CancellationToken cancellationToken = default);
    Task DeactivateUserAsync(Guid adminId, Guid userId, CancellationToken cancellationToken = default);
    Task ReactivateUserAsync(Guid adminId, Guid userId, CancellationToken cancellationToken = default);
    Task DeleteUserAsync(Guid adminId, Guid userId, CancellationToken cancellationToken = default);
    Task ForcePasswordResetAsync(Guid adminId, Guid userId, CancellationToken cancellationToken = default);
    Task RevokeSessionAsync(Guid adminId, Guid userId, Guid sessionId, CancellationToken cancellationToken = default);
    Task RevokeAllSessionsAsync(Guid adminId, Guid userId, CancellationToken cancellationToken = default);

    // ─── Course Oversight ───────────────────────────────────────
    Task<PaginatedResponse<AdminCourseListItemResponse>> GetCoursesAsync(AdminCourseListRequest request, CancellationToken cancellationToken = default);
    Task<AdminCourseDetailResponse> GetCourseDetailAsync(Guid courseId, CancellationToken cancellationToken = default);
    Task ForceArchiveCourseAsync(Guid adminId, Guid courseId, CancellationToken cancellationToken = default);
    Task ForceActivateCourseAsync(Guid adminId, Guid courseId, CancellationToken cancellationToken = default);
    Task TransferCourseOwnershipAsync(Guid adminId, Guid courseId, AdminTransferCourseRequest request, CancellationToken cancellationToken = default);
    Task DeleteCourseAsync(Guid adminId, Guid courseId, CancellationToken cancellationToken = default);

    // ─── Audit Logs ─────────────────────────────────────────────
    Task<PaginatedResponse<AuditLogResponse>> GetAuditLogsAsync(AuditLogListRequest request, CancellationToken cancellationToken = default);
    Task RecordAuditLogAsync(Guid performedByUserId, string performedByUserName,
        Domain.Entities.Admin.Enums.AuditAction action, Domain.Entities.Admin.Enums.AuditEntityType entityType,
        string? entityId = null, string? description = null, string? oldValues = null, string? newValues = null,
        string? ipAddress = null, CancellationToken cancellationToken = default);

    // ─── System Announcements ───────────────────────────────────
    Task<PaginatedResponse<SystemAnnouncementResponse>> GetSystemAnnouncementsAsync(int pageIndex = 1, int pageSize = 20, CancellationToken cancellationToken = default);
    Task<SystemAnnouncementResponse> CreateSystemAnnouncementAsync(Guid adminId, CreateSystemAnnouncementRequest request, CancellationToken cancellationToken = default);
    Task<SystemAnnouncementResponse> UpdateSystemAnnouncementAsync(Guid adminId, Guid announcementId, UpdateSystemAnnouncementRequest request, CancellationToken cancellationToken = default);
    Task DeleteSystemAnnouncementAsync(Guid adminId, Guid announcementId, CancellationToken cancellationToken = default);
    Task<List<ActiveSystemAnnouncementResponse>> GetActiveAnnouncementsAsync(string? userRole = null, CancellationToken cancellationToken = default);

    // ─── Storage ────────────────────────────────────────────────
    Task<StorageUsageResponse> GetStorageUsageAsync(CancellationToken cancellationToken = default);
}
