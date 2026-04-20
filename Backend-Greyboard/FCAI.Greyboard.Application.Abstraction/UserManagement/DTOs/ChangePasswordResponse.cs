namespace Greyboard.Application.Abstractions.UserManagement.DTOs;

public record ChangePasswordResponse
{
    public string Message { get; init; } = string.Empty;
}
