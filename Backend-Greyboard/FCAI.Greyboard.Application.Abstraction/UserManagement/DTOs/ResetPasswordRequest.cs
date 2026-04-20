namespace Greyboard.Application.Abstractions.UserManagement.DTOs;

public record ResetPasswordRequest
{
    public string Code { get; init; } = string.Empty;
    public string NewPassword { get; init; } = string.Empty;
    public string ConfirmNewPassword { get; init; } = string.Empty;
}
