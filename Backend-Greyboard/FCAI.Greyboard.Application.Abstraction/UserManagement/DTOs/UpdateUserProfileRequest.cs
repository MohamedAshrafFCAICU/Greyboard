namespace Greyboard.Application.Abstractions.UserManagement.DTOs;

public record UpdateUserProfileRequest
{
    public string FirstName { get; init; } = string.Empty;
    public string LastName { get; init; } = string.Empty;
    public string? PhoneNumber { get; init; }
    public string Country { get; init; } = string.Empty;
    public DateOnly DateOfBirth { get; init; }
    public string? Title { get; init; }
}
