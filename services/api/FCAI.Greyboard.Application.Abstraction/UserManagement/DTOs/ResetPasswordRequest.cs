namespace Greyboard.Application.Abstractions.UserManagement.DTOs;

public record ResetPasswordRequest
{
    public string Code { get; init; } = string.Empty;
    public string? Email { get; init; }
    public string? UsernameOrEmail { get; init; }
    public string NewPassword { get; init; } = string.Empty;
    public string ConfirmNewPassword { get; init; } = string.Empty;
}
