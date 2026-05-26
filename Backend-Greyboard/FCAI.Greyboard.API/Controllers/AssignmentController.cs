using System.Security.Claims;
using Greyboard.Application.Abstractions.Classwork.DTOs;
using Greyboard.Application.Abstractions.Classwork.Services;
using Greyboard.Application.Abstractions.SharedKernel.Constants;
using Greyboard.Application.Abstractions.SharedKernel.DTOs;
using Greyboard.Application.SharedKernel.Exceptions;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace Greyboard.API.Controllers;

[ApiController]
[Route("api/course/{courseId:guid}/assignments")]
[Authorize]
public class AssignmentController : ControllerBase
{
    private readonly IAssignmentService _assignmentService;

    public AssignmentController(IAssignmentService assignmentService)
    {
        _assignmentService = assignmentService;
    }

    [HttpPost]
    [ProducesResponseType(typeof(ApiResponse<AssignmentDetailResponse>), StatusCodes.Status201Created)]
    [ProducesResponseType(typeof(ApiValidationErrorResponse), StatusCodes.Status400BadRequest)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status401Unauthorized)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status403Forbidden)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status404NotFound)]
    public async Task<IActionResult> CreateAssignment(
        Guid courseId,
        [FromForm] CreateAssignmentRequest request,
        [FromForm] List<IFormFile>? attachments,
        CancellationToken cancellationToken)
    {
        var userId = GetAuthenticatedUserId();

        var files = ExtractFiles(attachments);

        var result = await _assignmentService.CreateAssignmentAsync(courseId, userId, request, files, cancellationToken);

        return StatusCode(StatusCodes.Status201Created, ApiResponse<AssignmentDetailResponse>.CreatedResponse(result, "Assignment created successfully."));
    }

    [HttpPut("{assignmentId:guid}")]
    [ProducesResponseType(typeof(ApiResponse<AssignmentDetailResponse>), StatusCodes.Status200OK)]
    [ProducesResponseType(typeof(ApiValidationErrorResponse), StatusCodes.Status400BadRequest)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status401Unauthorized)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status403Forbidden)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status404NotFound)]
    public async Task<IActionResult> UpdateAssignment(
        Guid courseId,
        Guid assignmentId,
        [FromForm] UpdateAssignmentRequest request,
        [FromForm] List<IFormFile>? newAttachments,
        CancellationToken cancellationToken)
    {
        var userId = GetAuthenticatedUserId();

        var files = newAttachments is { Count: > 0 } ? ExtractFiles(newAttachments) : null;

        var result = await _assignmentService.UpdateAssignmentAsync(courseId, assignmentId, userId, request, files, cancellationToken);

        return Ok(ApiResponse<AssignmentDetailResponse>.SuccessResponse(result, "Assignment updated successfully."));
    }

    [HttpDelete("{assignmentId:guid}")]
    [ProducesResponseType(typeof(ApiResponse<object>), StatusCodes.Status200OK)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status401Unauthorized)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status403Forbidden)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status404NotFound)]
    public async Task<IActionResult> DeleteAssignment(Guid courseId, Guid assignmentId, CancellationToken cancellationToken)
    {
        var userId = GetAuthenticatedUserId();
        await _assignmentService.DeleteAssignmentAsync(courseId, assignmentId, userId, cancellationToken);
        return Ok(ApiResponse<object>.SuccessResponse(new { }, "Assignment deleted successfully."));
    }

    [HttpGet]
    [ProducesResponseType(typeof(ApiResponse<List<AssignmentListItemResponse>>), StatusCodes.Status200OK)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status401Unauthorized)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status403Forbidden)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status404NotFound)]
    public async Task<IActionResult> GetAllAssignments(Guid courseId, CancellationToken cancellationToken)
    {
        var userId = GetAuthenticatedUserId();
        var result = await _assignmentService.GetAllAssignmentsAsync(courseId, userId, cancellationToken);
        return Ok(ApiResponse<List<AssignmentListItemResponse>>.SuccessResponse(result));
    }

    [HttpGet("{assignmentId:guid}")]
    [ProducesResponseType(typeof(ApiResponse<AssignmentDetailResponse>), StatusCodes.Status200OK)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status401Unauthorized)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status403Forbidden)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status404NotFound)]
    public async Task<IActionResult> GetAssignment(Guid courseId, Guid assignmentId, CancellationToken cancellationToken)
    {
        var userId = GetAuthenticatedUserId();
        var result = await _assignmentService.GetAssignmentByIdAsync(courseId, assignmentId, userId, cancellationToken);
        return Ok(ApiResponse<AssignmentDetailResponse>.SuccessResponse(result));
    }

    [HttpGet("{assignmentId:guid}/attachments/{attachmentId:guid}/download")]
    [ProducesResponseType(typeof(FileContentResult), StatusCodes.Status200OK)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status401Unauthorized)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status403Forbidden)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status404NotFound)]
    public async Task<IActionResult> DownloadAttachment(Guid courseId, Guid assignmentId, Guid attachmentId, CancellationToken cancellationToken)
    {
        var userId = GetAuthenticatedUserId();
        var downloadResult = await _assignmentService.DownloadAttachmentAsync(courseId, assignmentId, attachmentId, userId, cancellationToken);
        return File(downloadResult.Content, downloadResult.ContentType, downloadResult.FileName);
    }

    [HttpPost("{assignmentId:guid}/submissions")]
    [ProducesResponseType(typeof(ApiResponse<SubmissionResponse>), StatusCodes.Status201Created)]
    [ProducesResponseType(typeof(ApiValidationErrorResponse), StatusCodes.Status400BadRequest)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status401Unauthorized)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status403Forbidden)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status404NotFound)]
    public async Task<IActionResult> SubmitAssignment(Guid courseId, Guid assignmentId, List<IFormFile> files, CancellationToken cancellationToken)
    {
        var userId = GetAuthenticatedUserId();

        if (files is null || files.Count == 0)
            return BadRequest(ApiResponse<object>.FailureResponse(400, "At least one file is required for submission."));

        var fileData = ExtractFiles(files);

        var result = await _assignmentService.SubmitAssignmentAsync(courseId, assignmentId, userId, fileData, cancellationToken);

        return StatusCode(StatusCodes.Status201Created, ApiResponse<SubmissionResponse>.CreatedResponse(result, "Assignment submitted successfully."));
    }

    [HttpGet("{assignmentId:guid}/submissions/me")]
    [ProducesResponseType(typeof(ApiResponse<SubmissionResponse>), StatusCodes.Status200OK)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status401Unauthorized)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status403Forbidden)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status404NotFound)]
    public async Task<IActionResult> GetMySubmission(Guid courseId, Guid assignmentId, CancellationToken cancellationToken)
    {
        var userId = GetAuthenticatedUserId();
        var result = await _assignmentService.GetStudentSubmissionAsync(courseId, assignmentId, userId, cancellationToken);
        return Ok(ApiResponse<SubmissionResponse?>.SuccessResponse(result));
    }

    [HttpDelete("{assignmentId:guid}/submissions")]
    [ProducesResponseType(typeof(ApiResponse<object>), StatusCodes.Status200OK)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status401Unauthorized)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status403Forbidden)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status404NotFound)]
    public async Task<IActionResult> DeleteSubmission(Guid courseId, Guid assignmentId, CancellationToken cancellationToken)
    {
        var userId = GetAuthenticatedUserId();
        await _assignmentService.DeleteSubmissionAsync(courseId, assignmentId, userId, cancellationToken);
        return Ok(ApiResponse<object>.SuccessResponse(new { }, "Submission deleted successfully."));
    }

    [HttpGet("{assignmentId:guid}/submissions")]
    [ProducesResponseType(typeof(ApiResponse<List<AssignmentSubmissionListItemResponse>>), StatusCodes.Status200OK)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status401Unauthorized)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status403Forbidden)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status404NotFound)]
    public async Task<IActionResult> GetAssignmentSubmissions(Guid courseId, Guid assignmentId, CancellationToken cancellationToken)
    {
        var userId = GetAuthenticatedUserId();
        var result = await _assignmentService.GetAssignmentSubmissionsAsync(courseId, assignmentId, userId, cancellationToken);
        return Ok(ApiResponse<List<AssignmentSubmissionListItemResponse>>.SuccessResponse(result));
    }

    [HttpGet("{assignmentId:guid}/submissions/{submissionId:guid}")]
    [ProducesResponseType(typeof(ApiResponse<InstructorSubmissionDetailResponse>), StatusCodes.Status200OK)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status401Unauthorized)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status403Forbidden)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status404NotFound)]
    public async Task<IActionResult> GetSubmissionDetails(Guid courseId, Guid assignmentId, Guid submissionId, CancellationToken cancellationToken)
    {
        var userId = GetAuthenticatedUserId();
        var result = await _assignmentService.GetSubmissionDetailsForInstructorAsync(courseId, assignmentId, submissionId, userId, cancellationToken);
        return Ok(ApiResponse<InstructorSubmissionDetailResponse>.SuccessResponse(result));
    }

    [HttpGet("{assignmentId:guid}/submissions/{submissionId:guid}/attachments/{attachmentId:guid}/download")]
    [ProducesResponseType(typeof(FileContentResult), StatusCodes.Status200OK)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status401Unauthorized)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status403Forbidden)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status404NotFound)]
    public async Task<IActionResult> DownloadSubmissionAttachment(
        Guid courseId,
        Guid assignmentId,
        Guid submissionId,
        Guid attachmentId,
        CancellationToken cancellationToken)
    {
        var userId = GetAuthenticatedUserId();
        var downloadResult = await _assignmentService.DownloadSubmissionAttachmentAsync(
            courseId,
            assignmentId,
            submissionId,
            attachmentId,
            userId,
            cancellationToken);

        return File(downloadResult.Content, downloadResult.ContentType, downloadResult.FileName);
    }

    [HttpGet("{assignmentId:guid}/submissions/{submissionId:guid}/plagiarism-report")]
    [ProducesResponseType(typeof(ApiResponse<PlagiarismReportResponse>), StatusCodes.Status200OK)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status401Unauthorized)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status403Forbidden)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status404NotFound)]
    public async Task<IActionResult> GetPlagiarismReport(Guid courseId, Guid assignmentId, Guid submissionId, CancellationToken cancellationToken)
    {
        var userId = GetAuthenticatedUserId();
        var result = await _assignmentService.GetPlagiarismReportAsync(courseId, assignmentId, submissionId, userId, cancellationToken);
        return Ok(ApiResponse<PlagiarismReportResponse>.SuccessResponse(result));
    }

    [HttpPut("{assignmentId:guid}/submissions/{submissionId:guid}/plagiarism-status")]
    [ProducesResponseType(typeof(ApiResponse<object>), StatusCodes.Status200OK)]
    [ProducesResponseType(typeof(ApiValidationErrorResponse), StatusCodes.Status400BadRequest)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status401Unauthorized)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status403Forbidden)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status404NotFound)]
    public async Task<IActionResult> UpdatePlagiarismStatus(
        Guid courseId,
        Guid assignmentId,
        Guid submissionId,
        [FromBody] UpdatePlagiarismStatusRequest request,
        CancellationToken cancellationToken)
    {
        var userId = GetAuthenticatedUserId();
        await _assignmentService.UpdatePlagiarismStatusAsync(courseId, assignmentId, submissionId, userId, request, cancellationToken);
        return Ok(ApiResponse<object>.SuccessResponse(new { }, "Plagiarism status updated successfully."));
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

    private static List<(Stream Stream, string FileName, string? ContentType)> ExtractFiles(List<IFormFile>? formFiles)
    {
        if (formFiles is null || formFiles.Count == 0)
            return [];

        return formFiles
            .Where(f => f.Length > 0)
            .Select(f => (f.OpenReadStream(), f.FileName, (string?)f.ContentType))
            .ToList();
    }
}
