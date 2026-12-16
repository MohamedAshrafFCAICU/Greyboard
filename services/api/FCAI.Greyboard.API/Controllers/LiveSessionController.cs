using System.Security.Claims;
using Greyboard.Application.Abstractions.LiveSessions.DTOs;
using Greyboard.Application.Abstractions.LiveSessions.Services;
using Greyboard.Application.Abstractions.SharedKernel.Constants;
using Greyboard.Application.Abstractions.SharedKernel.DTOs;
using Greyboard.Application.SharedKernel.Exceptions;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace Greyboard.API.Controllers;

[ApiController]
[Route("api/courses/{courseId:guid}/live-sessions")]
[Authorize]
public class LiveSessionController : ControllerBase
{
    private readonly ILiveSessionService _liveSessionService;

    public LiveSessionController(ILiveSessionService liveSessionService)
    {
        _liveSessionService = liveSessionService;
    }

    [HttpGet]
    [ProducesResponseType(typeof(ApiResponse<List<LiveSessionResponse>>), StatusCodes.Status200OK)]
    public async Task<IActionResult> GetSessions(Guid courseId, CancellationToken cancellationToken)
    {
        var userId = GetAuthenticatedUserId();
        var result = await _liveSessionService.GetSessionsAsync(courseId, userId, cancellationToken);
        return Ok(ApiResponse<List<LiveSessionResponse>>.SuccessResponse(result));
    }

    [HttpPost]
    [ProducesResponseType(typeof(ApiResponse<LiveSessionResponse>), StatusCodes.Status201Created)]
    public async Task<IActionResult> CreateSession(Guid courseId, [FromBody] CreateLiveSessionRequest request, CancellationToken cancellationToken)
    {
        var userId = GetAuthenticatedUserId();
        var result = await _liveSessionService.CreateSessionAsync(courseId, userId, request, cancellationToken);
        return StatusCode(StatusCodes.Status201Created, ApiResponse<LiveSessionResponse>.CreatedResponse(result, "Live session created successfully."));
    }

    [HttpPost("{sessionId:guid}/start")]
    [ProducesResponseType(typeof(ApiResponse<LiveSessionResponse>), StatusCodes.Status200OK)]
    public async Task<IActionResult> StartSession(Guid courseId, Guid sessionId, CancellationToken cancellationToken)
    {
        var userId = GetAuthenticatedUserId();
        var result = await _liveSessionService.StartSessionAsync(courseId, userId, sessionId, cancellationToken);
        return Ok(ApiResponse<LiveSessionResponse>.SuccessResponse(result, "Live session started."));
    }

    [HttpPost("{sessionId:guid}/end")]
    [ProducesResponseType(typeof(ApiResponse<LiveSessionResponse>), StatusCodes.Status200OK)]
    public async Task<IActionResult> EndSession(Guid courseId, Guid sessionId, CancellationToken cancellationToken)
    {
        var userId = GetAuthenticatedUserId();
        var result = await _liveSessionService.EndSessionAsync(courseId, userId, sessionId, cancellationToken);
        return Ok(ApiResponse<LiveSessionResponse>.SuccessResponse(result, "Live session ended."));
    }

    [HttpDelete("{sessionId:guid}")]
    [ProducesResponseType(typeof(ApiResponse<object>), StatusCodes.Status200OK)]
    public async Task<IActionResult> DeleteSession(Guid courseId, Guid sessionId, CancellationToken cancellationToken)
    {
        var userId = GetAuthenticatedUserId();
        await _liveSessionService.DeleteSessionAsync(courseId, userId, sessionId, cancellationToken);
        return Ok(ApiResponse<object>.SuccessResponse(new { }, "Live session deleted."));
    }

    [HttpPost("{sessionId:guid}/join")]
    [ProducesResponseType(typeof(ApiResponse<JoinLiveSessionResponse>), StatusCodes.Status200OK)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status403Forbidden)]
    public async Task<IActionResult> JoinSession(
        Guid courseId,
        Guid sessionId,
        [FromBody] JoinLiveSessionRequest? request,
        CancellationToken cancellationToken)
    {
        var userId = GetAuthenticatedUserId();
        var clientHeader = Request.Headers["X-Greyboard-Client"].FirstOrDefault();
        var result = await _liveSessionService.JoinSessionAsync(
            courseId,
            userId,
            sessionId,
            request ?? new JoinLiveSessionRequest(),
            clientHeader,
            cancellationToken);
        return Ok(ApiResponse<JoinLiveSessionResponse>.SuccessResponse(result));
    }

    [HttpPost("{sessionId:guid}/violations")]
    [ProducesResponseType(typeof(ApiResponse<object>), StatusCodes.Status200OK)]
    public async Task<IActionResult> ReportViolation(
        Guid courseId,
        Guid sessionId,
        [FromBody] ReportLiveSessionViolationRequest request,
        CancellationToken cancellationToken)
    {
        var userId = GetAuthenticatedUserId();
        await _liveSessionService.ReportViolationAsync(courseId, userId, sessionId, request, cancellationToken);
        return Ok(ApiResponse<object>.SuccessResponse(new { }, "Violation recorded."));
    }

    [HttpGet("{sessionId:guid}/violations")]
    [ProducesResponseType(typeof(ApiResponse<List<LiveSessionViolationResponse>>), StatusCodes.Status200OK)]
    public async Task<IActionResult> GetViolations(Guid courseId, Guid sessionId, CancellationToken cancellationToken)
    {
        var userId = GetAuthenticatedUserId();
        var result = await _liveSessionService.GetViolationsAsync(courseId, userId, sessionId, cancellationToken);
        return Ok(ApiResponse<List<LiveSessionViolationResponse>>.SuccessResponse(result));
    }

    private Guid GetAuthenticatedUserId()
    {
        var userIdClaim = User.FindFirst(SystemConstants.ClaimTypes.UserId)?.Value
            ?? User.FindFirst(ClaimTypes.NameIdentifier)?.Value;

        if (string.IsNullOrEmpty(userIdClaim) || !Guid.TryParse(userIdClaim, out var userId))
            throw new UnauthorizedException("Unable to identify the authenticated user.");

        return userId;
    }
}
