namespace Greyboard.Application.Abstractions.UserManagement.DTOs;

public record ConfirmEmailRequest
{
    public string Code { get; init; } = string.Empty;
    public string? Email { get; init; }
    public string? UsernameOrEmail { get; init; }
}
