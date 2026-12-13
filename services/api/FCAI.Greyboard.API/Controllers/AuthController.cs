using Greyboard.Application.Abstractions.SharedKernel.DTOs;
using Greyboard.Application.Abstractions.UserManagement.DTOs;
using Greyboard.Application.Abstractions.UserManagement.Services;
using Microsoft.AspNetCore.Authorization;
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

    [HttpPost("resend-confirmation-email")]
    [ProducesResponseType(typeof(ApiResponse<ResendConfirmationEmailResponse>), StatusCodes.Status200OK)]
    [ProducesResponseType(typeof(ApiValidationErrorResponse), StatusCodes.Status400BadRequest)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status429TooManyRequests)]
    public async Task<IActionResult> ResendConfirmationEmail(
        [FromBody] ResendConfirmationEmailRequest request,
        CancellationToken cancellationToken)
    {
        var result = await _identityService.ResendConfirmationEmailAsync(request, cancellationToken);
        return Ok(ApiResponse<ResendConfirmationEmailResponse>.SuccessResponse(result));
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

    [HttpPost("login")]
    [ProducesResponseType(typeof(ApiResponse<LoginResponse>), StatusCodes.Status200OK)]
    [ProducesResponseType(typeof(ApiValidationErrorResponse), StatusCodes.Status400BadRequest)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status401Unauthorized)]
    public async Task<IActionResult> Login([FromBody] LoginRequest request, CancellationToken cancellationToken)
    {
        var ipAddress = HttpContext.Connection.RemoteIpAddress?.ToString();
        var userAgent = Request.Headers.UserAgent.ToString();

        var result = await _identityService.LoginAsync(request, ipAddress, userAgent, cancellationToken);
        return Ok(ApiResponse<LoginResponse>.SuccessResponse(result));
    }

    [HttpPost("login/external")]
    [ProducesResponseType(typeof(ApiResponse<ExternalLoginResponse>), StatusCodes.Status200OK)]
    [ProducesResponseType(typeof(ApiValidationErrorResponse), StatusCodes.Status400BadRequest)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status401Unauthorized)]
    public async Task<IActionResult> ExternalLogin([FromBody] ExternalLoginRequest request, CancellationToken cancellationToken)
    {
        var ipAddress = HttpContext.Connection.RemoteIpAddress?.ToString();
        var userAgent = Request.Headers.UserAgent.ToString();

        var result = await _identityService.ExternalLoginAsync(request, ipAddress, userAgent, cancellationToken);
        return Ok(ApiResponse<ExternalLoginResponse>.SuccessResponse(result));
    }


    [HttpPost("refresh-token")]
    [ProducesResponseType(typeof(ApiResponse<LoginResponse>), StatusCodes.Status200OK)]
    [ProducesResponseType(typeof(ApiValidationErrorResponse), StatusCodes.Status400BadRequest)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status401Unauthorized)]
    public async Task<IActionResult> RefreshToken([FromBody] RefreshTokenRequest request, CancellationToken cancellationToken)
    {
        var ipAddress = HttpContext.Connection.RemoteIpAddress?.ToString();
        var userAgent = Request.Headers.UserAgent.ToString();

        var result = await _identityService.RefreshTokenAsync(request.RefreshToken, ipAddress, userAgent, cancellationToken);
        return Ok(ApiResponse<LoginResponse>.SuccessResponse(result));
    }

    [HttpPost("logout")]
    [Authorize]
    [ProducesResponseType(typeof(ApiResponse<bool>), StatusCodes.Status200OK)]
    [ProducesResponseType(typeof(ApiValidationErrorResponse), StatusCodes.Status400BadRequest)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status401Unauthorized)]
    public async Task<IActionResult> Logout([FromBody] LogoutRequest request, CancellationToken cancellationToken)
    {
        await _identityService.LogoutAsync(request, cancellationToken);
        return Ok(ApiResponse<bool>.SuccessResponse(true, "Successfully logged out."));
    }

    [HttpPost("forgot-password")]
    [ProducesResponseType(typeof(ApiResponse<ForgotPasswordResponse>), StatusCodes.Status200OK)]
    [ProducesResponseType(typeof(ApiValidationErrorResponse), StatusCodes.Status400BadRequest)]
    public async Task<IActionResult> ForgotPassword([FromBody] ForgotPasswordRequest request, CancellationToken cancellationToken)
    {
        var result = await _identityService.ForgotPasswordAsync(request, cancellationToken);
        return Ok(ApiResponse<ForgotPasswordResponse>.SuccessResponse(result));
    }

    [HttpPost("reset-password")]
    [ProducesResponseType(typeof(ApiResponse<ForgotPasswordResponse>), StatusCodes.Status200OK)]
    [ProducesResponseType(typeof(ApiValidationErrorResponse), StatusCodes.Status400BadRequest)]
    [ProducesResponseType(typeof(ApiExceptionResponse), StatusCodes.Status404NotFound)]
    public async Task<IActionResult> ResetPassword([FromBody] ResetPasswordRequest request, CancellationToken cancellationToken)
    {
        var result = await _identityService.ResetPasswordAsync(request, cancellationToken);
        return Ok(ApiResponse<ForgotPasswordResponse>.SuccessResponse(result));
    }
}
