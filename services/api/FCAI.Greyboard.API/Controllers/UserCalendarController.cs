using System.Security.Claims;
using Greyboard.Application.Abstractions.Calendar.DTOs;
using Greyboard.Application.Abstractions.Calendar.Services;
using Greyboard.Application.Abstractions.SharedKernel.Constants;
using Greyboard.Application.Abstractions.SharedKernel.DTOs;
using Greyboard.Application.SharedKernel.Exceptions;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace Greyboard.API.Controllers;

[ApiController]
[Route("api/calendar")]
[Authorize]
public class UserCalendarController : ControllerBase
{
    private readonly IUserCalendarService _userCalendarService;

    public UserCalendarController(IUserCalendarService userCalendarService)
    {
        _userCalendarService = userCalendarService;
    }

    [HttpGet]
    [ProducesResponseType(typeof(ApiResponse<List<AggregatedCalendarEventResponse>>), StatusCodes.Status200OK)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status401Unauthorized)]
    public async Task<IActionResult> GetAggregatedEvents(
        [FromQuery] int? year,
        [FromQuery] int? month,
        CancellationToken cancellationToken)
    {
        var userId = GetAuthenticatedUserId();
        var result = await _userCalendarService.GetAggregatedEventsAsync(userId, year, month, cancellationToken);
        return Ok(ApiResponse<List<AggregatedCalendarEventResponse>>.SuccessResponse(result));
    }

    [HttpPost("events")]
    [ProducesResponseType(typeof(ApiResponse<List<UserCalendarEventResponse>>), StatusCodes.Status201Created)]
    [ProducesResponseType(typeof(ApiValidationErrorResponse), StatusCodes.Status400BadRequest)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status401Unauthorized)]
    public async Task<IActionResult> CreateEvent(
        [FromBody] CreateUserCalendarEventRequest request,
        CancellationToken cancellationToken)
    {
        var userId = GetAuthenticatedUserId();
        var result = await _userCalendarService.CreateEventAsync(userId, request, cancellationToken);
        return StatusCode(StatusCodes.Status201Created,
            ApiResponse<List<UserCalendarEventResponse>>.CreatedResponse(result, "Personal calendar event created successfully."));
    }

    [HttpPut("events/{eventId:guid}")]
    [ProducesResponseType(typeof(ApiResponse<UserCalendarEventResponse>), StatusCodes.Status200OK)]
    [ProducesResponseType(typeof(ApiValidationErrorResponse), StatusCodes.Status400BadRequest)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status401Unauthorized)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status404NotFound)]
    public async Task<IActionResult> UpdateEvent(
        Guid eventId,
        [FromBody] UpdateUserCalendarEventRequest request,
        CancellationToken cancellationToken)
    {
        var userId = GetAuthenticatedUserId();
        var result = await _userCalendarService.UpdateEventAsync(eventId, userId, request, cancellationToken);
        return Ok(ApiResponse<UserCalendarEventResponse>.SuccessResponse(result, "Personal calendar event updated successfully."));
    }

    [HttpDelete("events/{eventId:guid}")]
    [ProducesResponseType(typeof(ApiResponse<object>), StatusCodes.Status200OK)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status401Unauthorized)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status404NotFound)]
    public async Task<IActionResult> DeleteEvent(
        Guid eventId,
        [FromQuery] bool deleteAll = false,
        CancellationToken cancellationToken = default)
    {
        var userId = GetAuthenticatedUserId();
        await _userCalendarService.DeleteEventAsync(eventId, userId, deleteAll, cancellationToken);
        return Ok(ApiResponse<object>.SuccessResponse(new { }, "Personal calendar event deleted successfully."));
    }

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
