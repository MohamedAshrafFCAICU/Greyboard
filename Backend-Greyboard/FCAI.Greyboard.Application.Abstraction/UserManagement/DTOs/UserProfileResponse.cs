namespace Greyboard.Application.Abstractions.UserManagement.DTOs;

public record UserProfileResponse
{
    public Guid UserId { get; init; }
    public string FirstName { get; init; } = string.Empty;
    public string LastName { get; init; } = string.Empty;
    public string Email { get; init; } = string.Empty;
    public string? PhoneNumber { get; init; }
    public string? Country { get; init; }
    public DateOnly? DateOfBirth { get; init; }
    public string? Title { get; init; }
    public string? PictureUrl { get; init; }
}
