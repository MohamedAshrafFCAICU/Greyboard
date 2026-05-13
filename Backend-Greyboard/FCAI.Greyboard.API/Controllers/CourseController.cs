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
[Route("api/[controller]")]
[Authorize]
public class CourseController : ControllerBase
{
    private readonly ICourseService _courseService;

    public CourseController(ICourseService courseService)
    {
        _courseService = courseService;
    }

    [HttpPost]
    [ProducesResponseType(typeof(ApiResponse<CreateCourseResponse>), StatusCodes.Status201Created)]
    [ProducesResponseType(typeof(ApiValidationErrorResponse), StatusCodes.Status400BadRequest)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status401Unauthorized)]
    public async Task<IActionResult> CreateCourse([FromForm] CreateOrUpdateCourseRequest request, IFormFile? coverImage, CancellationToken cancellationToken)
    {
        var userId = GetAuthenticatedUserId();

        Stream? coverImageStream = null;
        string? coverImageFileName = null;
        string? coverImageContentType = null;

        if (coverImage != null)
        {
            coverImageStream = coverImage.OpenReadStream();
            coverImageFileName = coverImage.FileName;
            coverImageContentType = coverImage.ContentType;
        }

        var result = await _courseService.CreateCourseAsync(userId, request, coverImageStream, coverImageFileName, coverImageContentType, cancellationToken);
        return StatusCode(StatusCodes.Status201Created, ApiResponse<CreateCourseResponse>.CreatedResponse(result, "Course created successfully."));
    }

    [HttpGet("enrolled")]
    [ProducesResponseType(typeof(ApiResponse<List<CourseListItemResponse>>), StatusCodes.Status200OK)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status401Unauthorized)]
    public async Task<IActionResult> GetEnrolledCourses([FromQuery] string? search, CancellationToken cancellationToken)
    {
        var userId = GetAuthenticatedUserId();
        var result = await _courseService.GetEnrolledCoursesAsync(userId, search, cancellationToken);
        return Ok(ApiResponse<List<CourseListItemResponse>>.SuccessResponse(result));
    }

    [HttpGet("public")]
    [ProducesResponseType(typeof(ApiResponse<PaginatedResponse<CourseListItemResponse>>), StatusCodes.Status200OK)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status401Unauthorized)]
    public async Task<IActionResult> GetAllPublicCourses(
        [FromQuery] string? search,
        [FromQuery] int pageIndex = 1,
        [FromQuery] int pageSize = 10,
        CancellationToken cancellationToken = default)
    {
        var userId = GetAuthenticatedUserId();
        var result = await _courseService.GetAllPublicCoursesAsync(userId, search, pageIndex, pageSize, cancellationToken);
        return Ok(ApiResponse<PaginatedResponse<CourseListItemResponse>>.SuccessResponse(result));
    }

    [HttpGet("archived")]
    [ProducesResponseType(typeof(ApiResponse<List<CourseListItemResponse>>), StatusCodes.Status200OK)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status401Unauthorized)]
    public async Task<IActionResult> GetArchivedCourses([FromQuery] string? search, CancellationToken cancellationToken)
    {
        var userId = GetAuthenticatedUserId();
        var result = await _courseService.GetArchivedCoursesAsync(userId, search, cancellationToken);
        return Ok(ApiResponse<List<CourseListItemResponse>>.SuccessResponse(result));
    }

    [HttpGet("{id:guid}")]
    [ProducesResponseType(typeof(ApiResponse<GetCourseResponse>), StatusCodes.Status200OK)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status401Unauthorized)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status403Forbidden)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status404NotFound)]
    public async Task<IActionResult> GetCourse(Guid id, CancellationToken cancellationToken)
    {
        var userId = GetAuthenticatedUserId();
        var result = await _courseService.GetCourseByIdAsync(id, userId, cancellationToken);
        return Ok(ApiResponse<GetCourseResponse>.SuccessResponse(result));
    }

    [HttpPut("{id:guid}")]
    [ProducesResponseType(typeof(ApiResponse<GetCourseResponse>), StatusCodes.Status200OK)]
    [ProducesResponseType(typeof(ApiValidationErrorResponse), StatusCodes.Status400BadRequest)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status401Unauthorized)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status403Forbidden)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status404NotFound)]
    public async Task<IActionResult> UpdateCourse(Guid id, [FromForm] CreateOrUpdateCourseRequest request, IFormFile? coverImage, CancellationToken cancellationToken)
    {
        var userId = GetAuthenticatedUserId();

        Stream? coverImageStream = null;
        string? coverImageFileName = null;
        string? coverImageContentType = null;

        if (coverImage != null)
        {
            coverImageStream = coverImage.OpenReadStream();
            coverImageFileName = coverImage.FileName;
            coverImageContentType = coverImage.ContentType;
        }

        var result = await _courseService.UpdateCourseByIdAsync(id, userId, request, coverImageStream, coverImageFileName, coverImageContentType, cancellationToken);
        return Ok(ApiResponse<GetCourseResponse>.SuccessResponse(result, "Course updated successfully."));
    }

    [HttpPost("{id:guid}/leave")]
    [ProducesResponseType(typeof(ApiResponse<object>), StatusCodes.Status200OK)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status401Unauthorized)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status403Forbidden)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status404NotFound)]
    public async Task<IActionResult> LeaveCourse(Guid id, CancellationToken cancellationToken)
    {
        var userId = GetAuthenticatedUserId();
        await _courseService.LeaveCourseAsync(id, userId, cancellationToken);
        return Ok(ApiResponse<object>.SuccessResponse(new { }, "You have left the course successfully."));
    }

    [HttpDelete("{id:guid}")]
    [ProducesResponseType(typeof(ApiResponse<object>), StatusCodes.Status200OK)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status401Unauthorized)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status403Forbidden)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status404NotFound)]
    public async Task<IActionResult> DeleteCourse(Guid id, CancellationToken cancellationToken)
    {
        var userId = GetAuthenticatedUserId();
        await _courseService.DeleteCourseAsync(id, userId, cancellationToken);
        return Ok(ApiResponse<object>.SuccessResponse(new { }, "Course deleted successfully."));
    }

    [HttpPost("join")]
    [ProducesResponseType(typeof(ApiResponse<JoinCourseResponse>), StatusCodes.Status200OK)]
    [ProducesResponseType(typeof(ApiValidationErrorResponse), StatusCodes.Status400BadRequest)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status401Unauthorized)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status403Forbidden)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status404NotFound)]
    public async Task<IActionResult> JoinCourse([FromBody] JoinCourseRequest request, CancellationToken cancellationToken)
    {
        var userId = GetAuthenticatedUserId();
        var result = await _courseService.JoinCourseAsync(userId, request, cancellationToken);
        return Ok(ApiResponse<JoinCourseResponse>.SuccessResponse(result, $"You have been {result.Status.ToLower()} successfully."));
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
