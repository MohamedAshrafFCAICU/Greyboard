using System.Security.Claims;
using Greyboard.Application.Abstractions.CourseManagement.DTOs;
using Greyboard.Application.Abstractions.CourseManagement.Services;
using Greyboard.Application.Abstractions.SharedKernel.Constants;
using Greyboard.Application.Abstractions.SharedKernel.DTOs;
using Greyboard.Application.SharedKernel.Exceptions;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace Greyboard.API.Controllers;

[ApiController]
[Route("api/courses/{courseId:guid}/quizzes/{quizId:guid}/violation-captures")]
[Authorize]
public class ViolationCaptureController : ControllerBase
{
    private readonly IViolationCaptureService _violationCaptureService;

    public ViolationCaptureController(IViolationCaptureService violationCaptureService)
    {
        _violationCaptureService = violationCaptureService;
    }

    [HttpGet]
    [ProducesResponseType(typeof(ApiResponse<List<ViolationCaptureResponse>>), StatusCodes.Status200OK)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status401Unauthorized)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status403Forbidden)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status404NotFound)]
    public async Task<IActionResult> GetViolationCaptures(
        Guid courseId,
        Guid quizId,
        [FromQuery] Guid? submissionId,
        CancellationToken cancellationToken)
    {
        var userId = GetAuthenticatedUserId();
        var result = await _violationCaptureService.GetViolationCapturesAsync(courseId, userId, quizId, submissionId, cancellationToken);
        return Ok(ApiResponse<List<ViolationCaptureResponse>>.SuccessResponse(result));
    }

    [HttpGet("{fileName}")]
    [ProducesResponseType(typeof(FileContentResult), StatusCodes.Status200OK)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status400BadRequest)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status401Unauthorized)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status403Forbidden)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status404NotFound)]
    public async Task<IActionResult> DownloadViolationCapture(
        Guid courseId,
        Guid quizId,
        string fileName,
        CancellationToken cancellationToken)
    {
        var userId = GetAuthenticatedUserId();
        var (content, contentType, name) = await _violationCaptureService.GetViolationCaptureFileAsync(courseId, userId, quizId, fileName, cancellationToken);
        return File(content, contentType, name);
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
