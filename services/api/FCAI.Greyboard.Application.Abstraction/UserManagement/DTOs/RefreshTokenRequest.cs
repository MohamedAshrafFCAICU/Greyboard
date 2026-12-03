namespace Greyboard.Application.Abstractions.UserManagement.DTOs;

public record RefreshTokenRequest
{
    public string RefreshToken { get; init; } = string.Empty;
}
