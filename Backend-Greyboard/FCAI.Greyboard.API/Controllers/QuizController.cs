using System.Security.Claims;
using Greyboard.Application.Abstractions.CourseManagement.DTOs;
using Greyboard.Application.Abstractions.CourseManagement.Services;
using Greyboard.Application.Abstractions.SharedKernel.Constants;
using Greyboard.Application.Abstractions.SharedKernel.DTOs;
using Greyboard.Application.SharedKernel.Exceptions;
using FCAI.Greyboard.Application.Abstraction.SharedKernel.Services;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace Greyboard.API.Controllers;

[ApiController]
[Route("api/courses/{courseId:guid}/quizzes")]
[Authorize]
public class QuizController : ControllerBase
{
    private readonly IQuizService _quizService;

    public QuizController(IQuizService quizService)
    {
        _quizService = quizService;
    }

    [HttpPost]
    [ProducesResponseType(typeof(ApiResponse<object>), StatusCodes.Status201Created)]
    [ProducesResponseType(typeof(ApiValidationErrorResponse), StatusCodes.Status400BadRequest)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status401Unauthorized)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status403Forbidden)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status404NotFound)]
    public async Task<IActionResult> CreateQuiz(Guid courseId, [FromForm] CreateOrUpdateQuizRequest request, CancellationToken cancellationToken)
    {
        var userId = GetAuthenticatedUserId();
        var files = Request.HasFormContentType ? Request.Form.Files : null;
        var fileUploads = MapAttachments(files);
        await _quizService.CreateQuizAsync(courseId, userId, request, fileUploads, cancellationToken);
        return StatusCode(StatusCodes.Status201Created, ApiResponse<object>.CreatedResponse(new { }, "Quiz created successfully."));
    }

    [HttpPut]
    [ProducesResponseType(typeof(ApiResponse<object>), StatusCodes.Status200OK)]
    [ProducesResponseType(typeof(ApiValidationErrorResponse), StatusCodes.Status400BadRequest)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status401Unauthorized)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status403Forbidden)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status404NotFound)]
    public async Task<IActionResult> UpdateQuiz(Guid courseId, [FromForm] CreateOrUpdateQuizRequest request, CancellationToken cancellationToken)
    {
        var userId = GetAuthenticatedUserId();
        var files = Request.HasFormContentType ? Request.Form.Files : null;
        var fileUploads = MapAttachments(files);
        await _quizService.UpdateQuizAsync(courseId, userId, request, fileUploads, cancellationToken);
        return Ok(ApiResponse<object>.SuccessResponse(new { }, "Quiz updated successfully."));
    }

    [HttpDelete("{quizId:guid}")]
    [ProducesResponseType(typeof(ApiResponse<object>), StatusCodes.Status200OK)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status401Unauthorized)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status403Forbidden)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status404NotFound)]
    public async Task<IActionResult> RemoveQuiz(Guid courseId, Guid quizId, CancellationToken cancellationToken)
    {
        var userId = GetAuthenticatedUserId();
        await _quizService.RemoveQuizAsync(courseId, userId, quizId, cancellationToken);
        return Ok(ApiResponse<object>.SuccessResponse(new { }, "Quiz removed successfully."));
    }

    [HttpGet]
    [ProducesResponseType(typeof(ApiResponse<List<QuizListItemResponse>>), StatusCodes.Status200OK)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status401Unauthorized)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status403Forbidden)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status404NotFound)]
    public async Task<IActionResult> GetQuizzes(Guid courseId, CancellationToken cancellationToken)
    {
        var userId = GetAuthenticatedUserId();
        var result = await _quizService.GetQuizzesAsync(courseId, userId, cancellationToken);
        return Ok(ApiResponse<List<QuizListItemResponse>>.SuccessResponse(result));
    }

    [HttpGet("{quizId:guid}")]
    [ProducesResponseType(typeof(ApiResponse<QuizDetailResponse>), StatusCodes.Status200OK)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status401Unauthorized)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status403Forbidden)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status404NotFound)]
    public async Task<IActionResult> GetQuizById(Guid courseId, Guid quizId, CancellationToken cancellationToken)
    {
        var userId = GetAuthenticatedUserId();
        var result = await _quizService.GetQuizByIdAsync(courseId, userId, quizId, cancellationToken);
        return Ok(ApiResponse<QuizDetailResponse>.SuccessResponse(result));
    }

    [HttpPost("{quizId:guid}/submit")]
    [ProducesResponseType(typeof(ApiResponse<object>), StatusCodes.Status200OK)]
    [ProducesResponseType(typeof(ApiValidationErrorResponse), StatusCodes.Status400BadRequest)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status401Unauthorized)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status403Forbidden)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status404NotFound)]
    public async Task<IActionResult> SubmitQuiz(Guid courseId, Guid quizId, [FromForm] SubmitQuizRequest request, IFormFile? video, CancellationToken cancellationToken)
    {
        var userId = GetAuthenticatedUserId();
        
        FileUploadRequest? videoRequest = null;
        if (video != null)
        {
            videoRequest = new FileUploadRequest
            {
                Content = video.OpenReadStream(),
                FileName = video.FileName,
                ContentType = video.ContentType,
                Length = video.Length
            };
        }

        await _quizService.SubmitQuizAsync(courseId, userId, quizId, request, videoRequest, cancellationToken);
        return Ok(ApiResponse<object>.SuccessResponse(new { }, "Quiz submitted successfully."));
    }

    [HttpGet("{quizId:guid}/submissions")]
    [ProducesResponseType(typeof(ApiResponse<QuizSubmissionListResponse>), StatusCodes.Status200OK)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status401Unauthorized)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status403Forbidden)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status404NotFound)]
    public async Task<IActionResult> GetSubmissions(Guid courseId, Guid quizId, CancellationToken cancellationToken)
    {
        var userId = GetAuthenticatedUserId();
        var result = await _quizService.GetSubmissionsAsync(courseId, userId, quizId, cancellationToken);
        return Ok(ApiResponse<QuizSubmissionListResponse>.SuccessResponse(result));
    }

    [HttpGet("{quizId:guid}/submissions/{submissionId:guid}")]
    [ProducesResponseType(typeof(ApiResponse<QuizSubmissionDetailResponse>), StatusCodes.Status200OK)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status401Unauthorized)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status403Forbidden)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status404NotFound)]
    public async Task<IActionResult> GetSubmissionById(Guid courseId, Guid quizId, Guid submissionId, CancellationToken cancellationToken)
    {
        var userId = GetAuthenticatedUserId();
        var result = await _quizService.GetSubmissionByIdAsync(courseId, userId, quizId, submissionId, cancellationToken);
        return Ok(ApiResponse<QuizSubmissionDetailResponse>.SuccessResponse(result));
    }

    [HttpGet("{quizId:guid}/submissions/{submissionId:guid}/report")]
    [ProducesResponseType(typeof(ApiResponse<CheatingDetectionReportResponse>), StatusCodes.Status200OK)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status401Unauthorized)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status403Forbidden)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status404NotFound)]
    public async Task<IActionResult> GetReportBySubmissionId(Guid courseId, Guid quizId, Guid submissionId, CancellationToken cancellationToken)
    {
        var userId = GetAuthenticatedUserId();
        var result = await _quizService.GetReportBySubmissionIdAsync(courseId, userId, quizId, submissionId, cancellationToken);
        return Ok(ApiResponse<CheatingDetectionReportResponse>.SuccessResponse(result));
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

    private static Dictionary<int, FileUploadRequest>? MapAttachments(IFormFileCollection? attachments)
    {
        if (attachments == null || attachments.Count == 0) return null;

        var result = new Dictionary<int, FileUploadRequest>();
        foreach (var file in attachments)
        {
            // Try to parse the index from the form field name (e.g., name="0") 
            // or from the filename prefix (e.g., filename="0_image.png")
            string identifier = file.Name;
            
            if (identifier.Equals("attachments", StringComparison.OrdinalIgnoreCase) || string.IsNullOrWhiteSpace(identifier)) 
            {
                identifier = file.FileName.Split('_')[0];
            }

            if (int.TryParse(identifier, out var index))
            {
                result[index] = new FileUploadRequest
                {
                    Content = file.OpenReadStream(),
                    FileName = file.FileName,
                    ContentType = file.ContentType,
                    Length = file.Length
                };
            }
        }
        
        return result.Count > 0 ? result : null;
    }
}
