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
[Route("api/course/{courseId:guid}/calendar")]
[Authorize]
public class CourseCalendarController : ControllerBase
{
    private readonly  ICourseCalendarService _courseCalendarService;

    public CourseCalendarController(ICourseCalendarService courseCalendarService)
    {
        _courseCalendarService = courseCalendarService;
    }

    [HttpPost]
    [ProducesResponseType(typeof(ApiResponse<List<CourseCalendarEventResponse>>), StatusCodes.Status201Created)]
    [ProducesResponseType(typeof(ApiValidationErrorResponse), StatusCodes.Status400BadRequest)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status401Unauthorized)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status403Forbidden)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status404NotFound)]
    public async Task<IActionResult> CreateEvent(
        Guid courseId,
        [FromBody] CreateCourseCalendarEventRequest request,
        CancellationToken cancellationToken)
    {
        var userId = GetAuthenticatedUserId();
        var result = await _courseCalendarService.CreateEventAsync(courseId, userId, request, cancellationToken);
        return StatusCode(StatusCodes.Status201Created,
            ApiResponse<List<CourseCalendarEventResponse>>.CreatedResponse(result, "Calendar event created successfully."));
    }

    [HttpPut("{eventId:guid}")]
    [ProducesResponseType(typeof(ApiResponse<CourseCalendarEventResponse>), StatusCodes.Status200OK)]
    [ProducesResponseType(typeof(ApiValidationErrorResponse), StatusCodes.Status400BadRequest)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status401Unauthorized)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status403Forbidden)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status404NotFound)]
    public async Task<IActionResult> UpdateEvent(
        Guid courseId,
        Guid eventId,
        [FromBody] UpdateCourseCalendarEventRequest request,
        CancellationToken cancellationToken)
    {
        var userId = GetAuthenticatedUserId();
        var result = await _courseCalendarService.UpdateEventAsync(courseId, eventId, userId, request, cancellationToken);
        return Ok(ApiResponse<CourseCalendarEventResponse>.SuccessResponse(result, "Calendar event updated successfully."));
    }

    [HttpDelete("{eventId:guid}")]
    [ProducesResponseType(typeof(ApiResponse<object>), StatusCodes.Status200OK)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status401Unauthorized)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status403Forbidden)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status404NotFound)]
    public async Task<IActionResult> DeleteEvent(
        Guid courseId,
        Guid eventId,
        [FromQuery] bool deleteAll = false,
        CancellationToken cancellationToken = default)
    {
        var userId = GetAuthenticatedUserId();
        await _courseCalendarService.DeleteEventAsync(courseId, eventId, userId, deleteAll, cancellationToken);
        return Ok(ApiResponse<object>.SuccessResponse(new { }, "Calendar event deleted successfully."));
    }

    [HttpGet]
    [ProducesResponseType(typeof(ApiResponse<List<CourseCalendarEventResponse>>), StatusCodes.Status200OK)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status401Unauthorized)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status403Forbidden)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status404NotFound)]
    public async Task<IActionResult> GetCourseEvents(
        Guid courseId,
        [FromQuery] int? year,
        [FromQuery] int? month,
        CancellationToken cancellationToken)
    {
        var userId = GetAuthenticatedUserId();
        var result = await _courseCalendarService.GetCourseEventsAsync(courseId, userId, year, month, cancellationToken);
        return Ok(ApiResponse<List<CourseCalendarEventResponse>>.SuccessResponse(result));
    }

    [HttpGet("{eventId:guid}")]
    [ProducesResponseType(typeof(ApiResponse<CourseCalendarEventResponse>), StatusCodes.Status200OK)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status401Unauthorized)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status403Forbidden)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status404NotFound)]
    public async Task<IActionResult> GetEvent(
        Guid courseId,
        Guid eventId,
        CancellationToken cancellationToken)
    {
        var userId = GetAuthenticatedUserId();
        var result = await _courseCalendarService.GetEventByIdAsync(courseId, eventId, userId, cancellationToken);
        return Ok(ApiResponse<CourseCalendarEventResponse>.SuccessResponse(result));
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
