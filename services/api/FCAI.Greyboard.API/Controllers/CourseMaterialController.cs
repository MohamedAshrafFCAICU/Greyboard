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
[Route("api/course/{courseId:guid}/modules/{moduleId:guid}/content")]
[Authorize]
public class CourseMaterialController : ControllerBase
{
    private readonly ICourseMaterialService _materialService;

    public CourseMaterialController(ICourseMaterialService materialService)
    {
        _materialService = materialService;
    }

    [HttpPost]
    [ProducesResponseType(typeof(ApiResponse<CourseMaterialResponse>), StatusCodes.Status201Created)]
    [ProducesResponseType(typeof(ApiValidationErrorResponse), StatusCodes.Status400BadRequest)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status401Unauthorized)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status403Forbidden)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status404NotFound)]
    public async Task<IActionResult> AddContent(
        Guid courseId,
        Guid moduleId,
        IFormFile file,
        [FromForm] bool isDownloadable = false,
        [FromForm] bool isScreenProtected = false,
        CancellationToken cancellationToken = default)
    {
        var userId = GetAuthenticatedUserId();

        if (file is null || file.Length == 0)
            return BadRequest(ApiResponse<object>.FailureResponse(400, "A file is required."));

        var result = await _materialService.AddContentAsync(
            courseId,
            moduleId,
            userId,
            file.OpenReadStream(),
            file.FileName,
            file.ContentType,
            isDownloadable,
            isScreenProtected,
            cancellationToken);

        return StatusCode(StatusCodes.Status201Created, ApiResponse<CourseMaterialResponse>.CreatedResponse(result, "Content added successfully."));
    }

    [HttpGet]
    [ProducesResponseType(typeof(ApiResponse<List<CourseMaterialResponse>>), StatusCodes.Status200OK)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status401Unauthorized)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status403Forbidden)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status404NotFound)]
    public async Task<IActionResult> GetAllContent(Guid courseId, Guid moduleId, CancellationToken cancellationToken)
    {
        var userId = GetAuthenticatedUserId();
        var result = await _materialService.GetAllContentByModuleAsync(courseId, moduleId, userId, cancellationToken);
        return Ok(ApiResponse<List<CourseMaterialResponse>>.SuccessResponse(result));
    }

    [HttpGet("{materialId:guid}/download")]
    [ProducesResponseType(typeof(FileStreamResult), StatusCodes.Status200OK)]
    [ProducesResponseType(StatusCodes.Status206PartialContent)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status401Unauthorized)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status403Forbidden)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status404NotFound)]
    public async Task<IActionResult> DownloadContent(
        Guid courseId,
        Guid moduleId,
        Guid materialId,
        [FromQuery] string? mode = "download",
        CancellationToken cancellationToken = default)
    {
        var userId = GetAuthenticatedUserId();
        var isInlineView = string.Equals(mode, "view", StringComparison.OrdinalIgnoreCase);
        var streamResult = await _materialService.StreamContentAsync(courseId, moduleId, materialId, userId, isInlineView, cancellationToken);

        if (isInlineView)
        {
            Response.Headers["X-Content-Type-Options"] = "nosniff";
            Response.Headers["Cache-Control"] = "no-store, no-cache, must-revalidate";
            return File(streamResult.Content, streamResult.ContentType, enableRangeProcessing: true);
        }

        return File(streamResult.Content, streamResult.ContentType, streamResult.FileName, enableRangeProcessing: true);
    }

    [HttpPatch("{materialId:guid}/restrictions")]
    [ProducesResponseType(typeof(ApiResponse<CourseMaterialResponse>), StatusCodes.Status200OK)]
    [ProducesResponseType(typeof(ApiValidationErrorResponse), StatusCodes.Status400BadRequest)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status401Unauthorized)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status403Forbidden)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status404NotFound)]
    public async Task<IActionResult> UpdateContentRestrictions(
        Guid courseId,
        Guid moduleId,
        Guid materialId,
        [FromBody] UpdateCourseMaterialRestrictionsRequest request,
        CancellationToken cancellationToken = default)
    {
        var userId = GetAuthenticatedUserId();
        var result = await _materialService.UpdateContentRestrictionsAsync(courseId, moduleId, materialId, userId, request, cancellationToken);
        return Ok(ApiResponse<CourseMaterialResponse>.SuccessResponse(result, "Content restrictions updated successfully."));
    }

    [HttpDelete("{materialId:guid}")]
    [ProducesResponseType(typeof(ApiResponse<object>), StatusCodes.Status200OK)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status401Unauthorized)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status403Forbidden)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status404NotFound)]
    public async Task<IActionResult> RemoveContent(Guid courseId, Guid moduleId, Guid materialId, CancellationToken cancellationToken)
    {
        var userId = GetAuthenticatedUserId();
        await _materialService.RemoveContentAsync(courseId, moduleId, materialId, userId, cancellationToken);
        return Ok(ApiResponse<object>.SuccessResponse(new { }, "Content removed successfully."));
    }

    [HttpPut("reorder")]
    [ProducesResponseType(typeof(ApiResponse<List<CourseMaterialResponse>>), StatusCodes.Status200OK)]
    [ProducesResponseType(typeof(ApiValidationErrorResponse), StatusCodes.Status400BadRequest)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status401Unauthorized)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status403Forbidden)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status404NotFound)]
    public async Task<IActionResult> ReorderContent(Guid courseId, Guid moduleId, [FromBody] ReorderCourseMaterialsRequest request, CancellationToken cancellationToken)
    {
        var userId = GetAuthenticatedUserId();
        var result = await _materialService.ReorderContentAsync(courseId, moduleId, userId, request, cancellationToken);
        return Ok(ApiResponse<List<CourseMaterialResponse>>.SuccessResponse(result, "Content reordered successfully."));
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
