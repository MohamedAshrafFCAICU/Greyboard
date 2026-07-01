using System.Security.Claims;
using Greyboard.Application.Abstractions.Announcement.DTOs;
using Greyboard.Application.Abstractions.Announcement.Services;
using Greyboard.Application.Abstractions.SharedKernel.Constants;
using Greyboard.Application.Abstractions.SharedKernel.DTOs;
using Greyboard.Application.SharedKernel.Exceptions;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace Greyboard.API.Controllers;

[ApiController]
[Route("api/course/{courseId:guid}/announcements")]
[Authorize]
public class  AnnouncementController : ControllerBase
{
    private readonly  IAnnouncementService _announcementService;

    public AnnouncementController(IAnnouncementService announcementService)
    {
        _announcementService = announcementService;
    }

    [HttpPost]
    [ProducesResponseType(typeof(ApiResponse<AnnouncementDetailResponse>), StatusCodes.Status201Created)]
    [ProducesResponseType(typeof(ApiValidationErrorResponse), StatusCodes.Status400BadRequest)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status401Unauthorized)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status403Forbidden)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status404NotFound)]
    public async Task<IActionResult> CreateAnnouncement(
        Guid courseId,
        [FromForm] CreateAnnouncementRequest request,
        [FromForm] List<IFormFile>? attachments,
        CancellationToken cancellationToken)
    {
        var userId = GetAuthenticatedUserId();
        var files = ExtractFiles(attachments);

        var result = await _announcementService.CreateAnnouncementAsync(courseId, userId, request, files, cancellationToken);

        return  StatusCode(StatusCodes.Status201Created, ApiResponse<AnnouncementDetailResponse>.CreatedResponse(result, "Announcement created successfully."));
    }

    [HttpPut("{announcementId:guid}")]
    [ProducesResponseType(typeof(ApiResponse<AnnouncementDetailResponse>), StatusCodes.Status200OK)]
    [ProducesResponseType(typeof(ApiValidationErrorResponse), StatusCodes.Status400BadRequest)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status401Unauthorized)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status403Forbidden)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status404NotFound)]
    public async Task<IActionResult> UpdateAnnouncement(
        Guid courseId,
        Guid announcementId,
        [FromForm] UpdateAnnouncementRequest request,
        [FromForm] List<IFormFile>? newAttachments,
        CancellationToken cancellationToken)
    {
        var userId = GetAuthenticatedUserId();
        var files = newAttachments is { Count: > 0 } ? ExtractFiles(newAttachments) : null;

        var result = await _announcementService.UpdateAnnouncementAsync(courseId, announcementId, userId, request, files, cancellationToken);

        return Ok(ApiResponse<AnnouncementDetailResponse>.SuccessResponse(result, "Announcement updated successfully."));
    }

    [HttpDelete("{announcementId:guid}")]
    [ProducesResponseType(typeof(ApiResponse<object>), StatusCodes.Status200OK)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status401Unauthorized)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status403Forbidden)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status404NotFound)]
    public async Task<IActionResult> DeleteAnnouncement(Guid courseId, Guid announcementId, CancellationToken cancellationToken)
    {
        var userId = GetAuthenticatedUserId();
        await _announcementService.DeleteAnnouncementAsync(courseId, announcementId, userId, cancellationToken);
        return Ok(ApiResponse<object>.SuccessResponse(new { }, "Announcement deleted successfully."));
    }

    [HttpGet]
    [ProducesResponseType(typeof(ApiResponse<List<AnnouncementListItemResponse>>), StatusCodes.Status200OK)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status401Unauthorized)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status403Forbidden)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status404NotFound)]
    public async Task<IActionResult> GetAllAnnouncements(Guid courseId, CancellationToken cancellationToken)
    {
        var userId = GetAuthenticatedUserId();
        var result = await _announcementService.GetAllAnnouncementsAsync(courseId, userId, cancellationToken);
        return Ok(ApiResponse<List<AnnouncementListItemResponse>>.SuccessResponse(result));
    }

    [HttpGet("{announcementId:guid}")]
    [ProducesResponseType(typeof(ApiResponse<AnnouncementDetailResponse>), StatusCodes.Status200OK)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status401Unauthorized)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status403Forbidden)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status404NotFound)]
    public async Task<IActionResult> GetAnnouncement(Guid courseId, Guid announcementId, CancellationToken cancellationToken)
    {
        var userId = GetAuthenticatedUserId();
        var result = await _announcementService.GetAnnouncementByIdAsync(courseId, announcementId, userId, cancellationToken);
        return Ok(ApiResponse<AnnouncementDetailResponse>.SuccessResponse(result));
    }

    [HttpGet("{announcementId:guid}/attachments/{attachmentId:guid}/download")]
    [ProducesResponseType(typeof(FileContentResult), StatusCodes.Status200OK)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status401Unauthorized)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status403Forbidden)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status404NotFound)]
    public async Task<IActionResult> DownloadAttachment(Guid courseId, Guid announcementId, Guid attachmentId, CancellationToken cancellationToken)
    {
        var userId = GetAuthenticatedUserId();
        var downloadResult = await _announcementService.DownloadAttachmentAsync(courseId, announcementId, attachmentId, userId, cancellationToken);
        return File(downloadResult.Content, downloadResult.ContentType, downloadResult.FileName);
    }

    #region Comments

    [HttpPost("{announcementId:guid}/comments")]
    [ProducesResponseType(typeof(ApiResponse<AnnouncementCommentResponse>), StatusCodes.Status201Created)]
    [ProducesResponseType(typeof(ApiValidationErrorResponse), StatusCodes.Status400BadRequest)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status401Unauthorized)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status403Forbidden)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status404NotFound)]
    public async Task<IActionResult> AddComment(
        Guid courseId,
        Guid announcementId,
        [FromBody] CreateCommentRequest request,
        CancellationToken cancellationToken)
    {
        var userId = GetAuthenticatedUserId();
        var result = await _announcementService.AddCommentAsync(courseId, announcementId, userId, request, cancellationToken);

        return StatusCode(StatusCodes.Status201Created, ApiResponse<AnnouncementCommentResponse>.CreatedResponse(result, "Comment added successfully."));
    }

    [HttpPut("{announcementId:guid}/comments/{commentId:guid}")]
    [ProducesResponseType(typeof(ApiResponse<AnnouncementCommentResponse>), StatusCodes.Status200OK)]
    [ProducesResponseType(typeof(ApiValidationErrorResponse), StatusCodes.Status400BadRequest)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status401Unauthorized)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status403Forbidden)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status404NotFound)]
    public async Task<IActionResult> UpdateComment(
        Guid courseId,
        Guid announcementId,
        Guid commentId,
        [FromBody] UpdateCommentRequest request,
        CancellationToken cancellationToken)
    {
        var userId = GetAuthenticatedUserId();
        var result = await _announcementService.UpdateCommentAsync(courseId, announcementId, commentId, userId, request, cancellationToken);

        return Ok(ApiResponse<AnnouncementCommentResponse>.SuccessResponse(result, "Comment updated successfully."));
    }

    [HttpDelete("{announcementId:guid}/comments/{commentId:guid}")]
    [ProducesResponseType(typeof(ApiResponse<object>), StatusCodes.Status200OK)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status401Unauthorized)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status403Forbidden)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status404NotFound)]
    public async Task<IActionResult> DeleteComment(
        Guid courseId,
        Guid announcementId,
        Guid commentId,
        CancellationToken cancellationToken)
    {
        var userId = GetAuthenticatedUserId();
        await _announcementService.DeleteCommentAsync(courseId, announcementId, commentId, userId, cancellationToken);
        return Ok(ApiResponse<object>.SuccessResponse(new { }, "Comment deleted successfully."));
    }

    [HttpGet("{announcementId:guid}/comments")]
    [ProducesResponseType(typeof(ApiResponse<List<AnnouncementCommentResponse>>), StatusCodes.Status200OK)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status401Unauthorized)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status403Forbidden)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status404NotFound)]
    public async Task<IActionResult> GetComments(Guid courseId, Guid announcementId, CancellationToken cancellationToken)
    {
        var userId = GetAuthenticatedUserId();
        var result = await _announcementService.GetCommentsAsync(courseId, announcementId, userId, cancellationToken);
        return Ok(ApiResponse<List<AnnouncementCommentResponse>>.SuccessResponse(result));
    }

    [HttpPut("{announcementId:guid}/comments/{commentId:guid}/pin")]
    [ProducesResponseType(typeof(ApiResponse<object>), StatusCodes.Status200OK)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status401Unauthorized)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status403Forbidden)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status404NotFound)]
    public async Task<IActionResult> PinComment(Guid courseId, Guid announcementId, Guid commentId, CancellationToken cancellationToken)
    {
        var userId = GetAuthenticatedUserId();
        await _announcementService.PinCommentAsync(courseId, announcementId, commentId, userId, cancellationToken);
        return Ok(ApiResponse<object>.SuccessResponse(new { }, "Comment pinned successfully."));
    }

    [HttpPut("{announcementId:guid}/comments/{commentId:guid}/unpin")]
    [ProducesResponseType(typeof(ApiResponse<object>), StatusCodes.Status200OK)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status401Unauthorized)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status403Forbidden)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status404NotFound)]
    public async Task<IActionResult> UnpinComment(Guid courseId, Guid announcementId, Guid commentId, CancellationToken cancellationToken)
    {
        var userId = GetAuthenticatedUserId();
        await _announcementService.UnpinCommentAsync(courseId, announcementId, commentId, userId, cancellationToken);
        return Ok(ApiResponse<object>.SuccessResponse(new { }, "Comment unpinned successfully."));
    }

    #endregion

    #region Private Helpers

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

    private static List<(Stream Stream, string FileName, string? ContentType)> ExtractFiles(List<IFormFile>? formFiles)
    {
        if (formFiles is null || formFiles.Count == 0)
            return [];

        return formFiles
            .Where(f => f.Length > 0)
            .Select(f => (f.OpenReadStream(), f.FileName, (string?)f.ContentType))
            .ToList();
    }

    #endregion
}
