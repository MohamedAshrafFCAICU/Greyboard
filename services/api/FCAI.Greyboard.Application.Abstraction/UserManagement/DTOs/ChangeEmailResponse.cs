namespace Greyboard.Application.Abstractions.UserManagement.DTOs;

public record ChangeEmailResponse
{
    public string Message { get; init; } = string.Empty;
}
