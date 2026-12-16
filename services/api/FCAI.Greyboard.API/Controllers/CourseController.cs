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
    private readonly IEnrollmentService _enrollmentService;

    public CourseController(ICourseService courseService, IEnrollmentService enrollmentService)
    {
        _courseService = courseService;
        _enrollmentService = enrollmentService;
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

    [HttpPost("{id:guid}/archive")]
    [ProducesResponseType(typeof(ApiResponse<GetCourseResponse>), StatusCodes.Status200OK)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status400BadRequest)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status401Unauthorized)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status403Forbidden)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status404NotFound)]
    public async Task<IActionResult> ArchiveCourse(Guid id, CancellationToken cancellationToken)
    {
        var userId = GetAuthenticatedUserId();
        var result = await _courseService.ArchiveCourseAsync(id, userId, cancellationToken);
        return Ok(ApiResponse<GetCourseResponse>.SuccessResponse(result, "Course archived successfully."));
    }

    [HttpPost("{id:guid}/unarchive")]
    [ProducesResponseType(typeof(ApiResponse<GetCourseResponse>), StatusCodes.Status200OK)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status400BadRequest)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status401Unauthorized)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status403Forbidden)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status404NotFound)]
    public async Task<IActionResult> UnarchiveCourse(Guid id, CancellationToken cancellationToken)
    {
        var userId = GetAuthenticatedUserId();
        var result = await _courseService.UnarchiveCourseAsync(id, userId, cancellationToken);
        return Ok(ApiResponse<GetCourseResponse>.SuccessResponse(result, "Course unarchived successfully."));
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
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status400BadRequest)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status401Unauthorized)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status403Forbidden)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status404NotFound)]
    public async Task<IActionResult> DeleteCourse(
        Guid id,
        [FromQuery] DeleteCourseOptionsRequest? options = null,
        CancellationToken cancellationToken = default)
    {
        var userId = GetAuthenticatedUserId();
        var effectiveOptions = options ?? new DeleteCourseOptionsRequest { DeleteCourse = true };
        await _courseService.DeleteCourseAsync(id, userId, effectiveOptions, cancellationToken);

        var message = effectiveOptions.DeleteCourse
            ? "Course deleted successfully."
            : "Selected course data removed successfully.";

        return Ok(ApiResponse<object>.SuccessResponse(new { courseDeleted = effectiveOptions.DeleteCourse }, message));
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

    [HttpGet("{id:guid}/enrollments")]
    [ProducesResponseType(typeof(ApiResponse<GetCourseEnrollmentsResponse>), StatusCodes.Status200OK)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status401Unauthorized)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status403Forbidden)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status404NotFound)]
    public async Task<IActionResult> GetCourseEnrollments(Guid id, CancellationToken cancellationToken)
    {
        var userId = GetAuthenticatedUserId();
        var result = await _enrollmentService.GetCourseEnrollmentsAsync(id, userId, cancellationToken);
        return Ok(ApiResponse<GetCourseEnrollmentsResponse>.SuccessResponse(result));
    }

    [HttpGet("{id:guid}/waiting-list")]
    [ProducesResponseType(typeof(ApiResponse<GetWaitingListResponse>), StatusCodes.Status200OK)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status401Unauthorized)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status403Forbidden)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status404NotFound)]
    public async Task<IActionResult> GetWaitingList(Guid id, CancellationToken cancellationToken)
    {
        var userId = GetAuthenticatedUserId();
        var result = await _enrollmentService.GetWaitingListAsync(id, userId, cancellationToken);
        return Ok(ApiResponse<GetWaitingListResponse>.SuccessResponse(result));
    }

    [HttpPost("{id:guid}/enrollments/respond")]
    [ProducesResponseType(typeof(ApiResponse<object>), StatusCodes.Status200OK)]
    [ProducesResponseType(typeof(ApiValidationErrorResponse), StatusCodes.Status400BadRequest)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status401Unauthorized)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status403Forbidden)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status404NotFound)]
    public async Task<IActionResult> RespondToEnrollment(Guid id, [FromBody] RespondToEnrollmentRequest request, CancellationToken cancellationToken)
    {
        var userId = GetAuthenticatedUserId();
        await _enrollmentService.RespondToEnrollmentAsync(id, userId, request, cancellationToken);
        return Ok(ApiResponse<object>.SuccessResponse(new { }, "Enrollment response processed successfully."));
    }

    [HttpPost("{id:guid}/enrollments/respond-bulk")]
    [ProducesResponseType(typeof(ApiResponse<RespondToEnrollmentsBulkResponse>), StatusCodes.Status200OK)]
    [ProducesResponseType(typeof(ApiValidationErrorResponse), StatusCodes.Status400BadRequest)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status401Unauthorized)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status403Forbidden)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status404NotFound)]
    public async Task<IActionResult> RespondToEnrollmentsBulk(Guid id, [FromBody] RespondToEnrollmentsBulkRequest request, CancellationToken cancellationToken)
    {
        var userId = GetAuthenticatedUserId();
        var result = await _enrollmentService.RespondToEnrollmentsBulkAsync(id, userId, request, cancellationToken);
        return Ok(ApiResponse<RespondToEnrollmentsBulkResponse>.SuccessResponse(result, $"Processed {result.TotalProcessed} enrollments: {result.AcceptedCount} accepted, {result.RejectedCount} rejected, {result.RejectedDueToCapacityCount} rejected due to capacity."));
    }

    [HttpPost("{id:guid}/enrollments/manage")]
    [ProducesResponseType(typeof(ApiResponse<object>), StatusCodes.Status200OK)]
    [ProducesResponseType(typeof(ApiValidationErrorResponse), StatusCodes.Status400BadRequest)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status401Unauthorized)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status403Forbidden)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status404NotFound)]
    public async Task<IActionResult> ManageEnrollment(Guid id, [FromBody] ManageEnrollmentRequest request, CancellationToken cancellationToken)
    {
        var userId = GetAuthenticatedUserId();
        await _enrollmentService.ManageEnrollmentAsync(id, userId, request, cancellationToken);
        return Ok(ApiResponse<object>.SuccessResponse(new { }, "Enrollment action completed successfully."));
    }

    [HttpPost("{id:guid}/enrollments/{studentUserId:guid}/reset-device")]
    [ProducesResponseType(typeof(ApiResponse<object>), StatusCodes.Status200OK)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status400BadRequest)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status401Unauthorized)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status403Forbidden)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status404NotFound)]
    public async Task<IActionResult> ResetStudentDevice(Guid id, Guid studentUserId, CancellationToken cancellationToken)
    {
        var userId = GetAuthenticatedUserId();
        await _enrollmentService.ResetStudentDeviceAsync(id, userId, studentUserId, cancellationToken);
        return Ok(ApiResponse<object>.SuccessResponse(new { }, "Student bound device reset successfully. Their next device will be bound automatically."));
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
