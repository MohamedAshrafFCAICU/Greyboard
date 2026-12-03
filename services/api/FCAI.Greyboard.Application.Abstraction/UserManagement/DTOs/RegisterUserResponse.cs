namespace Greyboard.Application.Abstractions.UserManagement.DTOs;

public record RegisterUserResponse
{
    public Guid UserId { get; init; }
    public string Email { get; init; } = string.Empty;
    public string Username { get; init; } = string.Empty;
    public string FullName { get; init; } = string.Empty;
    public string Message { get; init; } = string.Empty;
}
