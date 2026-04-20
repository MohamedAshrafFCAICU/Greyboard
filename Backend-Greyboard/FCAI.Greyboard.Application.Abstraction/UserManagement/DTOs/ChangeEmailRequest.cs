namespace Greyboard.Application.Abstractions.UserManagement.DTOs;

public record ChangeEmailRequest
{
    public string NewEmail { get; init; } = string.Empty;
}
