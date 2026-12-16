using System.Security.Claims;
using Greyboard.Application.Abstractions.Notifications.DTOs;
using Greyboard.Application.Abstractions.Notifications.Services;
using Greyboard.Application.Abstractions.SharedKernel.Constants;
using Greyboard.Application.Abstractions.SharedKernel.DTOs;
using Greyboard.Application.SharedKernel.Exceptions;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace Greyboard.API.Controllers;

[ApiController]
[Route("api/notifications")]
[Authorize]
public class NotificationController : ControllerBase
{
    private readonly INotificationService _notificationService;

    public NotificationController(INotificationService notificationService)
    {
        _notificationService = notificationService;
    }

    [HttpGet("{top:int}")]
    [ProducesResponseType(typeof(ApiResponse<List<NotificationResponse>>), StatusCodes.Status200OK)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status401Unauthorized)]
    public async Task<IActionResult> GetTopNotifications(int top, CancellationToken cancellationToken)
    {
        var userId = GetAuthenticatedUserId();

        top = Math.Min(top, 100);

        var notifications = await _notificationService.GetTopNotificationsAsync(userId, top, cancellationToken);
        
        return Ok(ApiResponse<List<NotificationResponse>>.SuccessResponse(notifications));
    }

    [HttpPatch("{notificationId:guid}/read")]
    [ProducesResponseType(typeof(ApiResponse<object>), StatusCodes.Status200OK)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status401Unauthorized)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status403Forbidden)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status404NotFound)]
    public async Task<IActionResult> ReadNotification(Guid notificationId, CancellationToken cancellationToken)
    {
        var userId = GetAuthenticatedUserId();

        await _notificationService.ReadNotificationAsync(userId, notificationId, cancellationToken);
        
        return Ok(ApiResponse<object>.SuccessResponse(null, "Notification marked as read."));
    }

    [HttpPatch("read-all")]
    [ProducesResponseType(typeof(ApiResponse<object>), StatusCodes.Status200OK)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status401Unauthorized)]
    public async Task<IActionResult> ReadAllNotifications(CancellationToken cancellationToken)
    {
        var userId = GetAuthenticatedUserId();

        await _notificationService.ReadAllNotificationsAsync(userId, cancellationToken);

        return Ok(ApiResponse<object>.SuccessResponse(null, "All notifications marked as read."));
    }

    [HttpPost("device-tokens")]
    [ProducesResponseType(typeof(ApiResponse<DeviceTokenResponse>), StatusCodes.Status200OK)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status400BadRequest)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status401Unauthorized)]
    public async Task<IActionResult> RegisterDeviceToken([FromBody] RegisterDeviceTokenRequest request, CancellationToken cancellationToken)
    {
        var userId = GetAuthenticatedUserId();
        var result = await _notificationService.RegisterDeviceTokenAsync(userId, request, cancellationToken);
        return Ok(ApiResponse<DeviceTokenResponse>.SuccessResponse(result, "Device token registered for push notifications."));
    }

    [HttpDelete("device-tokens")]
    [ProducesResponseType(typeof(ApiResponse<object>), StatusCodes.Status200OK)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status400BadRequest)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status401Unauthorized)]
    public async Task<IActionResult> UnregisterDeviceToken(
        [FromQuery] string? token = null,
        [FromBody] UnregisterDeviceTokenRequest? request = null,
        CancellationToken cancellationToken = default)
    {
        var userId = GetAuthenticatedUserId();
        var effectiveToken = !string.IsNullOrWhiteSpace(token) ? token : request?.Token ?? string.Empty;
        await _notificationService.UnregisterDeviceTokenAsync(userId, effectiveToken, cancellationToken);
        return Ok(ApiResponse<object>.SuccessResponse(new { }, "Device token unregistered."));
    }

    [HttpPost("device-tokens/unregister")]
    [ProducesResponseType(typeof(ApiResponse<object>), StatusCodes.Status200OK)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status400BadRequest)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status401Unauthorized)]
    public async Task<IActionResult> UnregisterDeviceTokenPost([FromBody] UnregisterDeviceTokenRequest request, CancellationToken cancellationToken)
    {
        var userId = GetAuthenticatedUserId();
        await _notificationService.UnregisterDeviceTokenAsync(userId, request?.Token ?? string.Empty, cancellationToken);
        return Ok(ApiResponse<object>.SuccessResponse(new { }, "Device token unregistered."));
    }

    private Guid GetAuthenticatedUserId()
    {
        var userIdClaim = User.FindFirst(SystemConstants.ClaimTypes.UserId)?.Value
            ?? User.FindFirst(ClaimTypes.NameIdentifier)?.Value;
        if (string.IsNullOrEmpty(userIdClaim) || !Guid.TryParse(userIdClaim, out var userId))
            throw new UnauthorizedException("User is not authenticated.");
        
        return userId;
    }
}
