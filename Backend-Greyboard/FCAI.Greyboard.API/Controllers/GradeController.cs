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
[Authorize]
public class GradeController : ControllerBase
{
    private readonly IGradeService _gradeService;

    public GradeController(IGradeService gradeService)
    {
        _gradeService = gradeService;
    }

    // Feature 1: Grade individual quiz question answer
    [HttpPut("api/course/{courseId:guid}/quiz/{quizId:guid}/submissions/{submissionId:guid}/answers/{answerId:guid}/grade")]
    [ProducesResponseType(typeof(ApiResponse<object>), StatusCodes.Status200OK)]
    [ProducesResponseType(typeof(ApiValidationErrorResponse), StatusCodes.Status400BadRequest)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status403Forbidden)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status404NotFound)]
    public async Task<IActionResult> AssignQuestionAnswerGrade(
        Guid courseId, Guid quizId, Guid submissionId, Guid answerId,
        [FromBody] AssignQuestionAnswerGradeRequest request,
        CancellationToken cancellationToken)
    {
        var userId = GetAuthenticatedUserId();
        await _gradeService.AssignQuestionAnswerGradeAsync(courseId, quizId, submissionId, answerId, userId, request, cancellationToken);
        return Ok(ApiResponse<object>.SuccessResponse(new { }, "Question answer graded successfully."));
    }

    // Feature 2: Grade an entire submission
    [HttpPut("api/course/{courseId:guid}/grades/{type}/{itemId:guid}/submissions/{submissionId:guid}/grade")]
    [ProducesResponseType(typeof(ApiResponse<object>), StatusCodes.Status200OK)]
    [ProducesResponseType(typeof(ApiValidationErrorResponse), StatusCodes.Status400BadRequest)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status403Forbidden)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status404NotFound)]
    public async Task<IActionResult> AssignSubmissionGrade(
        Guid courseId, string type, Guid itemId, Guid submissionId,
        [FromBody] AssignSubmissionGradeRequest request,
        CancellationToken cancellationToken)
    {
        var userId = GetAuthenticatedUserId();
        await _gradeService.AssignSubmissionGradeAsync(courseId, type, itemId, submissionId, userId, request, cancellationToken);
        return Ok(ApiResponse<object>.SuccessResponse(new { }, "Submission graded successfully."));
    }

    // Feature 3: Publish grades
    [HttpPost("api/course/{courseId:guid}/grades/{type}/{itemId:guid}/publish")]
    [ProducesResponseType(typeof(ApiResponse<object>), StatusCodes.Status200OK)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status403Forbidden)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status404NotFound)]
    public async Task<IActionResult> PublishGrades(
        Guid courseId, string type, Guid itemId,
        CancellationToken cancellationToken)
    {
        var userId = GetAuthenticatedUserId();
        await _gradeService.PublishGradesAsync(courseId, type, itemId, userId, cancellationToken);
        return Ok(ApiResponse<object>.SuccessResponse(new { }, "Grades published successfully."));
    }

    // Feature 4: Get gradebook
    [HttpGet("api/course/{courseId:guid}/gradebook")]
    [ProducesResponseType(typeof(ApiResponse<GradeBookResponse>), StatusCodes.Status200OK)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status403Forbidden)]
    public async Task<IActionResult> GetGradeBook(
        Guid courseId,
        CancellationToken cancellationToken)
    {
        var userId = GetAuthenticatedUserId();
        var result = await _gradeService.GetGradeBookAsync(courseId, userId, cancellationToken);
        return Ok(ApiResponse<GradeBookResponse>.SuccessResponse(result));
    }

    // Feature 5: Assign grade by student + gradeItem
    [HttpPut("api/course/{courseId:guid}/gradebook/grade-items/{gradeItemId:guid}/students/{studentUserId:guid}/grade")]
    [ProducesResponseType(typeof(ApiResponse<object>), StatusCodes.Status200OK)]
    [ProducesResponseType(typeof(ApiValidationErrorResponse), StatusCodes.Status400BadRequest)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status403Forbidden)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status404NotFound)]
    public async Task<IActionResult> AssignGradeByStudent(
        Guid courseId, Guid gradeItemId, Guid studentUserId,
        [FromBody] AssignGradeByStudentRequest request,
        CancellationToken cancellationToken)
    {
        var userId = GetAuthenticatedUserId();
        await _gradeService.AssignGradeByStudentAsync(courseId, gradeItemId, studentUserId, userId, request, cancellationToken);
        return Ok(ApiResponse<object>.SuccessResponse(new { }, "Grade assigned successfully."));
    }

    // Feature 6: Reorder grade items
    [HttpPut("api/course/{courseId:guid}/gradebook/grade-items/reorder")]
    [ProducesResponseType(typeof(ApiResponse<object>), StatusCodes.Status200OK)]
    [ProducesResponseType(typeof(ApiValidationErrorResponse), StatusCodes.Status400BadRequest)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status403Forbidden)]
    public async Task<IActionResult> ReorderGradeItems(
        Guid courseId,
        [FromBody] ReorderGradeItemsRequest request,
        CancellationToken cancellationToken)
    {
        var userId = GetAuthenticatedUserId();
        await _gradeService.ReorderGradeItemsAsync(courseId, userId, request, cancellationToken);
        return Ok(ApiResponse<object>.SuccessResponse(new { }, "Grade items reordered successfully."));
    }

    // Feature 7: Update grade item total points
    [HttpPut("api/course/{courseId:guid}/gradebook/grade-items/{gradeItemId:guid}/total-points")]
    [ProducesResponseType(typeof(ApiResponse<object>), StatusCodes.Status200OK)]
    [ProducesResponseType(typeof(ApiValidationErrorResponse), StatusCodes.Status400BadRequest)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status403Forbidden)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status404NotFound)]
    public async Task<IActionResult> UpdateGradeItemTotalPoints(
        Guid courseId, Guid gradeItemId,
        [FromBody] UpdateGradeItemTotalPointsRequest request,
        CancellationToken cancellationToken)
    {
        var userId = GetAuthenticatedUserId();
        await _gradeService.UpdateGradeItemTotalPointsAsync(courseId, gradeItemId, userId, request, cancellationToken);
        return Ok(ApiResponse<object>.SuccessResponse(new { }, "Grade item total points updated successfully."));
    }

    // Feature 8: Import external grades from Excel
    [HttpPost("api/course/{courseId:guid}/gradebook/external-grades")]
    [ProducesResponseType(typeof(ApiResponse<object>), StatusCodes.Status200OK)]
    [ProducesResponseType(typeof(ApiValidationErrorResponse), StatusCodes.Status400BadRequest)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status403Forbidden)]
    public async Task<IActionResult> AddExternalGrades(
        Guid courseId,
        IFormFile file,
        CancellationToken cancellationToken)
    {
        var userId = GetAuthenticatedUserId();

        if (file is null || file.Length == 0)
            return BadRequest(ApiResponse<object>.FailureResponse(400, "A valid Excel file is required."));

        using var stream = file.OpenReadStream();
        await _gradeService.AddExternalGradesAsync(courseId, userId, stream, cancellationToken);
        return Ok(ApiResponse<object>.SuccessResponse(new { }, "External grades imported successfully."));
    }

    // Feature 9: Download gradebook as Excel
    [HttpGet("api/course/{courseId:guid}/gradebook/download")]
    [ProducesResponseType(typeof(FileContentResult), StatusCodes.Status200OK)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status403Forbidden)]
    public async Task<IActionResult> DownloadGradeBook(
        Guid courseId,
        CancellationToken cancellationToken)
    {
        var userId = GetAuthenticatedUserId();
        var bytes = await _gradeService.DownloadGradeBookAsync(courseId, userId, cancellationToken);
        return File(bytes, "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet", "gradebook.xlsx");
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
