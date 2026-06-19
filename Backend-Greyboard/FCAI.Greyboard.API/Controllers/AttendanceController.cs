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
[Route("api/course/{courseId:guid}/attendance")]
[Authorize]
public class AttendanceController : ControllerBase
{
    private readonly IAttendanceService _attendanceService;

    public AttendanceController(IAttendanceService attendanceService)
    {
        _attendanceService = attendanceService;
    }

    [HttpPost("generate")]
    [ProducesResponseType(typeof(ApiResponse<GenerateQRCodeResponse>), StatusCodes.Status201Created)]
    [ProducesResponseType(typeof(ApiValidationErrorResponse), StatusCodes.Status400BadRequest)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status401Unauthorized)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status403Forbidden)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status404NotFound)]
    public async Task<IActionResult> GenerateQRCode(
        Guid courseId,
        [FromBody] GenerateQRCodeRequest request,
        CancellationToken cancellationToken)
    {
        var userId = GetAuthenticatedUserId();
        var result = await _attendanceService.GenerateQRCodeAsync(courseId, userId, request, cancellationToken);
        return StatusCode(StatusCodes.Status201Created, ApiResponse<GenerateQRCodeResponse>.CreatedResponse(result, "QR code generated successfully."));
    }

    [HttpPost("scan")]
    [ProducesResponseType(typeof(ApiResponse<object>), StatusCodes.Status200OK)]
    [ProducesResponseType(typeof(ApiValidationErrorResponse), StatusCodes.Status400BadRequest)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status401Unauthorized)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status403Forbidden)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status404NotFound)]
    public async Task<IActionResult> ScanQRCode(
        Guid courseId,
        [FromBody] ScanQRCodeRequest request,
        CancellationToken cancellationToken)
    {
        var userId = GetAuthenticatedUserId();
        await _attendanceService.ScanQRCodeAsync(courseId, userId, request, cancellationToken);
        return Ok(ApiResponse<object>.SuccessResponse(new { }, "Attendance recorded successfully."));
    }

    [HttpPost("{attendanceId:guid}/students")]
    [ProducesResponseType(typeof(ApiResponse<object>), StatusCodes.Status200OK)]
    [ProducesResponseType(typeof(ApiValidationErrorResponse), StatusCodes.Status400BadRequest)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status401Unauthorized)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status403Forbidden)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status404NotFound)]
    public async Task<IActionResult> AddStudentManually(
        Guid courseId,
        Guid attendanceId,
        [FromBody] AddStudentAttendanceRequest request,
        CancellationToken cancellationToken)
    {
        var userId = GetAuthenticatedUserId();
        await _attendanceService.AddStudentAttendanceManuallyAsync(courseId, attendanceId, userId, request, cancellationToken);
        return Ok(ApiResponse<object>.SuccessResponse(new { }, "Student attendance added successfully."));
    }

    [HttpDelete("{attendanceId:guid}")]
    [ProducesResponseType(typeof(ApiResponse<object>), StatusCodes.Status200OK)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status401Unauthorized)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status403Forbidden)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status404NotFound)]
    public async Task<IActionResult> DeleteAttendance(
        Guid courseId,
        Guid attendanceId,
        CancellationToken cancellationToken)
    {
        var userId = GetAuthenticatedUserId();
        await _attendanceService.DeleteAttendanceAsync(courseId, attendanceId, userId, cancellationToken);
        return Ok(ApiResponse<object>.SuccessResponse(new { }, "Attendance deleted successfully."));
    }

    [HttpDelete("{attendanceId:guid}/scans/{scanId:guid}")]
    [ProducesResponseType(typeof(ApiResponse<object>), StatusCodes.Status200OK)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status401Unauthorized)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status403Forbidden)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status404NotFound)]
    public async Task<IActionResult> RemoveStudentScan(
        Guid courseId,
        Guid attendanceId,
        Guid scanId,
        CancellationToken cancellationToken)
    {
        var userId = GetAuthenticatedUserId();
        await _attendanceService.RemoveStudentScanAsync(courseId, attendanceId, scanId, userId, cancellationToken);
        return Ok(ApiResponse<object>.SuccessResponse(new { }, "Student scan removed successfully."));
    }

    [HttpGet]
    [ProducesResponseType(typeof(ApiResponse<List<AttendanceListResponse>>), StatusCodes.Status200OK)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status401Unauthorized)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status403Forbidden)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status404NotFound)]
    public async Task<IActionResult> GetAllAttendances(
        Guid courseId,
        CancellationToken cancellationToken)
    {
        var userId = GetAuthenticatedUserId();
        var result = await _attendanceService.GetAllAttendancesAsync(courseId, userId, cancellationToken);
        return Ok(ApiResponse<List<AttendanceListResponse>>.SuccessResponse(result));
    }

    [HttpGet("{attendanceId:guid}/scans")]
    [ProducesResponseType(typeof(ApiResponse<List<AttendanceScanResponse>>), StatusCodes.Status200OK)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status401Unauthorized)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status403Forbidden)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status404NotFound)]
    public async Task<IActionResult> GetScansByAttendanceId(
        Guid courseId,
        Guid attendanceId,
        CancellationToken cancellationToken)
    {
        var userId = GetAuthenticatedUserId();
        var result = await _attendanceService.GetScansByAttendanceIdAsync(courseId, attendanceId, userId, cancellationToken);
        return Ok(ApiResponse<List<AttendanceScanResponse>>.SuccessResponse(result));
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
