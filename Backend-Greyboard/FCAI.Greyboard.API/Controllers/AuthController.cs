using Greyboard.Application.Abstractions.SharedKernel.DTOs;
using Greyboard.Application.Abstractions.UserManagement.DTOs;
using Greyboard.Application.Abstractions.UserManagement.Services;
using Microsoft.AspNetCore.Mvc;
using Microsoft.Extensions.Options;
using Greyboard.Infrastructure.SharedKernel.Email;
using FCAI.Greyboard.Application.Abstraction.UserManagement.DTOs;

namespace Greyboard.API.Controllers;

[ApiController]
[Route("api/[controller]")]
public class AuthController : ControllerBase
{
    private readonly IIdentityService _identityService;
    private readonly EmailSettings _emailSettings;

    public AuthController(
        IIdentityService identityService,
        IOptions<EmailSettings> emailSettings)
    {
        _identityService = identityService;
        _emailSettings = emailSettings.Value;
    }

    [HttpPost("register")]
    [ProducesResponseType(typeof(ApiResponse<RegisterUserResponse>), StatusCodes.Status201Created)]
    [ProducesResponseType(typeof(ApiValidationErrorResponse), StatusCodes.Status400BadRequest)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status409Conflict)]
    public async Task<IActionResult> Register([FromBody] RegisterUserRequest request, CancellationToken cancellationToken)
    {
        var result = await _identityService.RegisterUserAsync(request, cancellationToken);
        return StatusCode(StatusCodes.Status201Created, ApiResponse<RegisterUserResponse>.CreatedResponse(result));
    }


    [HttpPost("confirm-email")]
    [ProducesResponseType(typeof(ApiResponse<ConfirmEmailResponse>), StatusCodes.Status200OK)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status400BadRequest)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status404NotFound)]
    public async Task<IActionResult> ConfirmEmail(
        [FromBody] ConfirmEmailRequest request,
        CancellationToken cancellationToken)
    {
        var result = await _identityService.ConfirmEmailAsync(request, cancellationToken);
        return Ok(ApiResponse<ConfirmEmailResponse>.SuccessResponse(result));
    }


    [HttpGet("confirm-email/{code}")]
    [ProducesResponseType(StatusCodes.Status302Found)]
    [ProducesResponseType(StatusCodes.Status400BadRequest)]
    [ApiExplorerSettings(IgnoreApi = true)] 
    public async Task<IActionResult> ConfirmEmailDirect(
        string code,
        CancellationToken cancellationToken)
    {
        try
        {
            await _identityService.ConfirmEmailAsync(
                new ConfirmEmailRequest { Code = code },
                cancellationToken);

            return Redirect($"{_emailSettings.ClientBaseUrl}/login?emailConfirmed=true");
        }
        catch
        {
            return Redirect($"{_emailSettings.ClientBaseUrl}/login?emailConfirmed=false&error=invalid_or_expired");
        }
    }
}
