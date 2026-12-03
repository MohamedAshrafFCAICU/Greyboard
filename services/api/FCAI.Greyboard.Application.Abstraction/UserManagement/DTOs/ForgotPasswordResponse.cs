namespace Greyboard.Application.Abstractions.UserManagement.DTOs;

public record ForgotPasswordResponse
{
    public string Message { get; init; } = string.Empty;
}
