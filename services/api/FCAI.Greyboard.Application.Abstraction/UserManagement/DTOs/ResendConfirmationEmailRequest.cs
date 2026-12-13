namespace Greyboard.Application.Abstractions.UserManagement.DTOs;

public record ResendConfirmationEmailRequest
{
    public string? Email { get; init; }
    public string? UsernameOrEmail { get; init; }
}
