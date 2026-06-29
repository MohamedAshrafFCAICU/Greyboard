using System.Security.Claims;
using Greyboard.Application.Abstractions.Admin.DTOs;
using Greyboard.Application.Abstractions.Admin.Services;
using Greyboard.Application.Abstractions.SharedKernel.Constants;
using Greyboard.Application.Abstractions.SharedKernel.DTOs;
using Greyboard.Application.SharedKernel.Exceptions;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace Greyboard.API.Controllers;

[ApiController]
[Route("api/admin")]
[Authorize(Roles = SystemConstants.Roles.Admin)]
public class AdminController : ControllerBase
{
    private readonly IAdminService _adminService;

    public AdminController(IAdminService adminService)
    {
        _adminService = adminService;
    }

    // ═══════════════════════════════════════════════════════════
    // DASHBOARD
    // ═══════════════════════════════════════════════════════════

    [HttpGet("dashboard")]
    [ProducesResponseType(typeof(ApiResponse<AdminDashboardResponse>), StatusCodes.Status200OK)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status401Unauthorized)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status403Forbidden)]
    public async Task<IActionResult> GetDashboard(CancellationToken cancellationToken)
    {
        var result = await _adminService.GetDashboardAsync(cancellationToken);
        return Ok(ApiResponse<AdminDashboardResponse>.SuccessResponse(result));
    }

    // ═══════════════════════════════════════════════════════════
    // USER MANAGEMENT
    // ═══════════════════════════════════════════════════════════

    [HttpGet("users")]
    [ProducesResponseType(typeof(ApiResponse<PaginatedResponse<AdminUserListItemResponse>>), StatusCodes.Status200OK)]
    public async Task<IActionResult> GetUsers([FromQuery] AdminUserListRequest request, CancellationToken cancellationToken)
    {
        var result = await _adminService.GetUsersAsync(request, cancellationToken);
        return Ok(ApiResponse<PaginatedResponse<AdminUserListItemResponse>>.SuccessResponse(result));
    }

    [HttpGet("users/{userId:guid}")]
    [ProducesResponseType(typeof(ApiResponse<AdminUserDetailResponse>), StatusCodes.Status200OK)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status404NotFound)]
    public async Task<IActionResult> GetUserDetail(Guid userId, CancellationToken cancellationToken)
    {
        var result = await _adminService.GetUserDetailAsync(userId, cancellationToken);
        return Ok(ApiResponse<AdminUserDetailResponse>.SuccessResponse(result));
    }

    [HttpPost("users")]
    [ProducesResponseType(typeof(ApiResponse<AdminUserListItemResponse>), StatusCodes.Status201Created)]
    [ProducesResponseType(typeof(ApiValidationErrorResponse), StatusCodes.Status400BadRequest)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status409Conflict)]
    public async Task<IActionResult> CreateUser([FromBody] AdminCreateUserRequest request, CancellationToken cancellationToken)
    {
        var adminId = GetAuthenticatedUserId();
        var result = await _adminService.CreateUserAsync(adminId, request, cancellationToken);
        return StatusCode(StatusCodes.Status201Created, ApiResponse<AdminUserListItemResponse>.CreatedResponse(result, "User created successfully."));
    }

    [HttpPut("users/{userId:guid}")]
    [ProducesResponseType(typeof(ApiResponse<AdminUserListItemResponse>), StatusCodes.Status200OK)]
    [ProducesResponseType(typeof(ApiValidationErrorResponse), StatusCodes.Status400BadRequest)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status404NotFound)]
    public async Task<IActionResult> UpdateUser(Guid userId, [FromBody] AdminUpdateUserRequest request, CancellationToken cancellationToken)
    {
        var adminId = GetAuthenticatedUserId();
        var result = await _adminService.UpdateUserAsync(adminId, userId, request, cancellationToken);
        return Ok(ApiResponse<AdminUserListItemResponse>.SuccessResponse(result, "User updated successfully."));
    }

    [HttpPost("users/{userId:guid}/change-role")]
    [ProducesResponseType(typeof(ApiResponse<object>), StatusCodes.Status200OK)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status404NotFound)]
    public async Task<IActionResult> ChangeUserRole(Guid userId, [FromBody] AdminChangeUserRoleRequest request, CancellationToken cancellationToken)
    {
        var adminId = GetAuthenticatedUserId();
        await _adminService.ChangeUserRoleAsync(adminId, userId, request, cancellationToken);
        return Ok(ApiResponse<object>.SuccessResponse(new { }, $"User role changed to '{request.Role}' successfully."));
    }

    [HttpPost("users/{userId:guid}/deactivate")]
    [ProducesResponseType(typeof(ApiResponse<object>), StatusCodes.Status200OK)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status404NotFound)]
    public async Task<IActionResult> DeactivateUser(Guid userId, CancellationToken cancellationToken)
    {
        var adminId = GetAuthenticatedUserId();
        await _adminService.DeactivateUserAsync(adminId, userId, cancellationToken);
        return Ok(ApiResponse<object>.SuccessResponse(new { }, "User account deactivated successfully."));
    }

    [HttpPost("users/{userId:guid}/reactivate")]
    [ProducesResponseType(typeof(ApiResponse<object>), StatusCodes.Status200OK)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status404NotFound)]
    public async Task<IActionResult> ReactivateUser(Guid userId, CancellationToken cancellationToken)
    {
        var adminId = GetAuthenticatedUserId();
        await _adminService.ReactivateUserAsync(adminId, userId, cancellationToken);
        return Ok(ApiResponse<object>.SuccessResponse(new { }, "User account reactivated successfully."));
    }

    [HttpDelete("users/{userId:guid}")]
    [ProducesResponseType(typeof(ApiResponse<object>), StatusCodes.Status200OK)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status404NotFound)]
    public async Task<IActionResult> DeleteUser(Guid userId, CancellationToken cancellationToken)
    {
        var adminId = GetAuthenticatedUserId();
        await _adminService.DeleteUserAsync(adminId, userId, cancellationToken);
        return Ok(ApiResponse<object>.SuccessResponse(new { }, "User account deleted successfully."));
    }

    [HttpPost("users/{userId:guid}/force-password-reset")]
    [ProducesResponseType(typeof(ApiResponse<object>), StatusCodes.Status200OK)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status404NotFound)]
    public async Task<IActionResult> ForcePasswordReset(Guid userId, CancellationToken cancellationToken)
    {
        var adminId = GetAuthenticatedUserId();
        await _adminService.ForcePasswordResetAsync(adminId, userId, cancellationToken);
        return Ok(ApiResponse<object>.SuccessResponse(new { }, "Password reset initiated for user."));
    }

    [HttpPost("users/{userId:guid}/sessions/{sessionId:guid}/revoke")]
    [ProducesResponseType(typeof(ApiResponse<object>), StatusCodes.Status200OK)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status404NotFound)]
    public async Task<IActionResult> RevokeSession(Guid userId, Guid sessionId, CancellationToken cancellationToken)
    {
        var adminId = GetAuthenticatedUserId();
        await _adminService.RevokeSessionAsync(adminId, userId, sessionId, cancellationToken);
        return Ok(ApiResponse<object>.SuccessResponse(new { }, "Session revoked successfully."));
    }

    [HttpPost("users/{userId:guid}/sessions/revoke-all")]
    [ProducesResponseType(typeof(ApiResponse<object>), StatusCodes.Status200OK)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status404NotFound)]
    public async Task<IActionResult> RevokeAllSessions(Guid userId, CancellationToken cancellationToken)
    {
        var adminId = GetAuthenticatedUserId();
        await _adminService.RevokeAllSessionsAsync(adminId, userId, cancellationToken);
        return Ok(ApiResponse<object>.SuccessResponse(new { }, "All sessions revoked for user."));
    }

    // ═══════════════════════════════════════════════════════════
    // COURSE OVERSIGHT
    // ═══════════════════════════════════════════════════════════

    [HttpGet("courses")]
    [ProducesResponseType(typeof(ApiResponse<PaginatedResponse<AdminCourseListItemResponse>>), StatusCodes.Status200OK)]
    public async Task<IActionResult> GetCourses([FromQuery] AdminCourseListRequest request, CancellationToken cancellationToken)
    {
        var result = await _adminService.GetCoursesAsync(request, cancellationToken);
        return Ok(ApiResponse<PaginatedResponse<AdminCourseListItemResponse>>.SuccessResponse(result));
    }

    [HttpGet("courses/{courseId:guid}")]
    [ProducesResponseType(typeof(ApiResponse<AdminCourseDetailResponse>), StatusCodes.Status200OK)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status404NotFound)]
    public async Task<IActionResult> GetCourseDetail(Guid courseId, CancellationToken cancellationToken)
    {
        var result = await _adminService.GetCourseDetailAsync(courseId, cancellationToken);
        return Ok(ApiResponse<AdminCourseDetailResponse>.SuccessResponse(result));
    }

    [HttpPost("courses/{courseId:guid}/archive")]
    [ProducesResponseType(typeof(ApiResponse<object>), StatusCodes.Status200OK)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status404NotFound)]
    public async Task<IActionResult> ForceArchiveCourse(Guid courseId, CancellationToken cancellationToken)
    {
        var adminId = GetAuthenticatedUserId();
        await _adminService.ForceArchiveCourseAsync(adminId, courseId, cancellationToken);
        return Ok(ApiResponse<object>.SuccessResponse(new { }, "Course archived successfully."));
    }

    [HttpPost("courses/{courseId:guid}/activate")]
    [ProducesResponseType(typeof(ApiResponse<object>), StatusCodes.Status200OK)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status404NotFound)]
    public async Task<IActionResult> ForceActivateCourse(Guid courseId, CancellationToken cancellationToken)
    {
        var adminId = GetAuthenticatedUserId();
        await _adminService.ForceActivateCourseAsync(adminId, courseId, cancellationToken);
        return Ok(ApiResponse<object>.SuccessResponse(new { }, "Course activated successfully."));
    }

    [HttpPost("courses/{courseId:guid}/transfer")]
    [ProducesResponseType(typeof(ApiResponse<object>), StatusCodes.Status200OK)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status404NotFound)]
    public async Task<IActionResult> TransferCourseOwnership(Guid courseId, [FromBody] AdminTransferCourseRequest request, CancellationToken cancellationToken)
    {
        var adminId = GetAuthenticatedUserId();
        await _adminService.TransferCourseOwnershipAsync(adminId, courseId, request, cancellationToken);
        return Ok(ApiResponse<object>.SuccessResponse(new { }, "Course ownership transferred successfully."));
    }

    [HttpDelete("courses/{courseId:guid}")]
    [ProducesResponseType(typeof(ApiResponse<object>), StatusCodes.Status200OK)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status404NotFound)]
    public async Task<IActionResult> DeleteCourse(Guid courseId, CancellationToken cancellationToken)
    {
        var adminId = GetAuthenticatedUserId();
        await _adminService.DeleteCourseAsync(adminId, courseId, cancellationToken);
        return Ok(ApiResponse<object>.SuccessResponse(new { }, "Course deleted successfully."));
    }

    // ═══════════════════════════════════════════════════════════
    // AUDIT LOGS
    // ═══════════════════════════════════════════════════════════

    [HttpGet("audit-logs")]
    [ProducesResponseType(typeof(ApiResponse<PaginatedResponse<AuditLogResponse>>), StatusCodes.Status200OK)]
    public async Task<IActionResult> GetAuditLogs([FromQuery] AuditLogListRequest request, CancellationToken cancellationToken)
    {
        var result = await _adminService.GetAuditLogsAsync(request, cancellationToken);
        return Ok(ApiResponse<PaginatedResponse<AuditLogResponse>>.SuccessResponse(result));
    }

    // ═══════════════════════════════════════════════════════════
    // SYSTEM ANNOUNCEMENTS
    // ═══════════════════════════════════════════════════════════

    [HttpGet("announcements")]
    [ProducesResponseType(typeof(ApiResponse<PaginatedResponse<SystemAnnouncementResponse>>), StatusCodes.Status200OK)]
    public async Task<IActionResult> GetSystemAnnouncements([FromQuery] int pageIndex = 1, [FromQuery] int pageSize = 20, CancellationToken cancellationToken = default)
    {
        var result = await _adminService.GetSystemAnnouncementsAsync(pageIndex, pageSize, cancellationToken);
        return Ok(ApiResponse<PaginatedResponse<SystemAnnouncementResponse>>.SuccessResponse(result));
    }

    [HttpPost("announcements")]
    [ProducesResponseType(typeof(ApiResponse<SystemAnnouncementResponse>), StatusCodes.Status201Created)]
    [ProducesResponseType(typeof(ApiValidationErrorResponse), StatusCodes.Status400BadRequest)]
    public async Task<IActionResult> CreateSystemAnnouncement([FromBody] CreateSystemAnnouncementRequest request, CancellationToken cancellationToken)
    {
        var adminId = GetAuthenticatedUserId();
        var result = await _adminService.CreateSystemAnnouncementAsync(adminId, request, cancellationToken);
        return StatusCode(StatusCodes.Status201Created, ApiResponse<SystemAnnouncementResponse>.CreatedResponse(result, "System announcement created."));
    }

    [HttpPut("announcements/{announcementId:guid}")]
    [ProducesResponseType(typeof(ApiResponse<SystemAnnouncementResponse>), StatusCodes.Status200OK)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status404NotFound)]
    public async Task<IActionResult> UpdateSystemAnnouncement(Guid announcementId, [FromBody] UpdateSystemAnnouncementRequest request, CancellationToken cancellationToken)
    {
        var adminId = GetAuthenticatedUserId();
        var result = await _adminService.UpdateSystemAnnouncementAsync(adminId, announcementId, request, cancellationToken);
        return Ok(ApiResponse<SystemAnnouncementResponse>.SuccessResponse(result, "System announcement updated."));
    }

    [HttpDelete("announcements/{announcementId:guid}")]
    [ProducesResponseType(typeof(ApiResponse<object>), StatusCodes.Status200OK)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status404NotFound)]
    public async Task<IActionResult> DeleteSystemAnnouncement(Guid announcementId, CancellationToken cancellationToken)
    {
        var adminId = GetAuthenticatedUserId();
        await _adminService.DeleteSystemAnnouncementAsync(adminId, announcementId, cancellationToken);
        return Ok(ApiResponse<object>.SuccessResponse(new { }, "System announcement deleted."));
    }

    /// <summary>
    /// Public endpoint for all authenticated users to see active system announcements.
    /// </summary>
    [HttpGet("announcements/active")]
    [Authorize] // Any authenticated user, not just admin
    [ProducesResponseType(typeof(ApiResponse<List<ActiveSystemAnnouncementResponse>>), StatusCodes.Status200OK)]
    public async Task<IActionResult> GetActiveAnnouncements(CancellationToken cancellationToken)
    {
        var userRole = User.FindFirst(SystemConstants.ClaimTypes.Role)?.Value;
        var result = await _adminService.GetActiveAnnouncementsAsync(userRole, cancellationToken);
        return Ok(ApiResponse<List<ActiveSystemAnnouncementResponse>>.SuccessResponse(result));
    }

    // ═══════════════════════════════════════════════════════════
    // STORAGE
    // ═══════════════════════════════════════════════════════════

    [HttpGet("storage")]
    [ProducesResponseType(typeof(ApiResponse<StorageUsageResponse>), StatusCodes.Status200OK)]
    public async Task<IActionResult> GetStorageUsage(CancellationToken cancellationToken)
    {
        var result = await _adminService.GetStorageUsageAsync(cancellationToken);
        return Ok(ApiResponse<StorageUsageResponse>.SuccessResponse(result));
    }

    // ═══════════════════════════════════════════════════════════
    // HELPERS
    // ═══════════════════════════════════════════════════════════

    private Guid GetAuthenticatedUserId()
    {
        var userIdClaim = User.FindFirst(SystemConstants.ClaimTypes.UserId)?.Value
            ?? User.FindFirst(ClaimTypes.NameIdentifier)?.Value;

        if (string.IsNullOrEmpty(userIdClaim) || !Guid.TryParse(userIdClaim, out var userId))
        {
            throw new UnauthorizedException("Unable to identify the authenticated user.");
        }

        return userId;
    }
}
