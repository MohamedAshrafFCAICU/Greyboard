namespace Greyboard.Application.Abstractions.UserManagement.DTOs;

public record RegisterUserRequest
{
    public string FirstName { get; init; } = string.Empty;
    public string LastName { get; init; } = string.Empty;
    public string Username { get; init; } = string.Empty;
    public string Email { get; init; } = string.Empty;
    public string Password { get; init; } = string.Empty;
    public string ConfirmPassword { get; init; } = string.Empty;
    public string? Title { get; init; }
    public string? PhoneNumber { get; init; }
    public DateOnly DateOfBirth { get; init; }
    public string Country { get; init; } = string.Empty;
}
