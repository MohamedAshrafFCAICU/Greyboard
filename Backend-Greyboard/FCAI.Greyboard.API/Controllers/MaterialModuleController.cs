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
[Route("api/course/{courseId:guid}/modules")]
[Authorize]
public class MaterialModuleController : ControllerBase
{
    private readonly IMaterialModuleService _moduleService;

    public MaterialModuleController(IMaterialModuleService moduleService)
    {
        _moduleService = moduleService;
    }

    [HttpPost]
    [ProducesResponseType(typeof(ApiResponse<MaterialModuleResponse>), StatusCodes.Status201Created)]
    [ProducesResponseType(typeof(ApiValidationErrorResponse), StatusCodes.Status400BadRequest)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status401Unauthorized)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status403Forbidden)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status404NotFound)]
    public async Task<IActionResult> CreateModule(Guid courseId, [FromBody] CreateOrUpdateMaterialModuleRequest request, CancellationToken cancellationToken)
    {
        var userId = GetAuthenticatedUserId();
        var result = await _moduleService.CreateModuleAsync(courseId, userId, request, cancellationToken);
        return StatusCode(StatusCodes.Status201Created, ApiResponse<MaterialModuleResponse>.CreatedResponse(result, "Module created successfully."));
    }

    [HttpGet]
    [ProducesResponseType(typeof(ApiResponse<List<MaterialModuleResponse>>), StatusCodes.Status200OK)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status401Unauthorized)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status403Forbidden)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status404NotFound)]
    public async Task<IActionResult> GetAllModules(Guid courseId, CancellationToken cancellationToken)
    {
        var userId = GetAuthenticatedUserId();
        var result = await _moduleService.GetAllModulesAsync(courseId, userId, cancellationToken);
        return Ok(ApiResponse<List<MaterialModuleResponse>>.SuccessResponse(result));
    }

    [HttpGet("with-content")]
    [ProducesResponseType(typeof(ApiResponse<List<MaterialModuleWithContentResponse>>), StatusCodes.Status200OK)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status401Unauthorized)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status403Forbidden)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status404NotFound)]
    public async Task<IActionResult> GetAllModulesWithContent(Guid courseId, CancellationToken cancellationToken)
    {
        var userId = GetAuthenticatedUserId();
        var result = await _moduleService.GetAllModulesWithContentAsync(courseId, userId, cancellationToken);
        return Ok(ApiResponse<List<MaterialModuleWithContentResponse>>.SuccessResponse(result));
    }

    [HttpGet("{moduleId:guid}")]
    [ProducesResponseType(typeof(ApiResponse<MaterialModuleResponse>), StatusCodes.Status200OK)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status401Unauthorized)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status403Forbidden)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status404NotFound)]
    public async Task<IActionResult> GetModule(Guid courseId, Guid moduleId, CancellationToken cancellationToken)
    {
        var userId = GetAuthenticatedUserId();
        var result = await _moduleService.GetModuleByIdAsync(courseId, moduleId, userId, cancellationToken);
        return Ok(ApiResponse<MaterialModuleResponse>.SuccessResponse(result));
    }

    [HttpPut("{moduleId:guid}")]
    [ProducesResponseType(typeof(ApiResponse<MaterialModuleResponse>), StatusCodes.Status200OK)]
    [ProducesResponseType(typeof(ApiValidationErrorResponse), StatusCodes.Status400BadRequest)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status401Unauthorized)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status403Forbidden)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status404NotFound)]
    public async Task<IActionResult> UpdateModule(Guid courseId, Guid moduleId, [FromBody] CreateOrUpdateMaterialModuleRequest request, CancellationToken cancellationToken)
    {
        var userId = GetAuthenticatedUserId();
        var result = await _moduleService.UpdateModuleAsync(courseId, moduleId, userId, request, cancellationToken);
        return Ok(ApiResponse<MaterialModuleResponse>.SuccessResponse(result, "Module updated successfully."));
    }

    [HttpDelete("{moduleId:guid}")]
    [ProducesResponseType(typeof(ApiResponse<object>), StatusCodes.Status200OK)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status401Unauthorized)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status403Forbidden)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status404NotFound)]
    public async Task<IActionResult> DeleteModule(Guid courseId, Guid moduleId, CancellationToken cancellationToken)
    {
        var userId = GetAuthenticatedUserId();
        await _moduleService.DeleteModuleAsync(courseId, moduleId, userId, cancellationToken);
        return Ok(ApiResponse<object>.SuccessResponse(new { }, "Module deleted successfully."));
    }

    [HttpPut("reorder")]
    [ProducesResponseType(typeof(ApiResponse<List<MaterialModuleResponse>>), StatusCodes.Status200OK)]
    [ProducesResponseType(typeof(ApiValidationErrorResponse), StatusCodes.Status400BadRequest)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status401Unauthorized)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status403Forbidden)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status404NotFound)]
    public async Task<IActionResult> ReorderModules(Guid courseId, [FromBody] ReorderMaterialModulesRequest request, CancellationToken cancellationToken)
    {
        var userId = GetAuthenticatedUserId();
        var result = await _moduleService.ReorderModulesAsync(courseId, userId, request, cancellationToken);
        return Ok(ApiResponse<List<MaterialModuleResponse>>.SuccessResponse(result, "Modules reordered successfully."));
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
