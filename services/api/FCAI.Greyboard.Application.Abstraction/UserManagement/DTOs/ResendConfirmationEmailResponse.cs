namespace Greyboard.Application.Abstractions.UserManagement.DTOs;

public record ResendConfirmationEmailResponse
{
    public string Message { get; init; } = string.Empty;
    public int CooldownSeconds { get; init; }
}
