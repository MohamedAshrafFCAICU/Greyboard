namespace Greyboard.Application.Abstractions.UserManagement.DTOs;

public record ForgotPasswordRequest
{
    public string Email { get; init; } = string.Empty;
}
