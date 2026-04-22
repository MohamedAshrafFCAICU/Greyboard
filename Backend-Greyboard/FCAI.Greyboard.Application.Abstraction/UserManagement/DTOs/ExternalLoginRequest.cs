using FCAI.Greyboard.Application.Abstraction.UserManagement.Enums;

namespace FCAI.Greyboard.Application.Abstraction.UserManagement.DTOs;

public class ExternalLoginRequest
{
    public ExternalAuthProvider Provider { get; set; }
    public string Token { get; set; } = string.Empty;
    public string Username { get; set; } = string.Empty;
    public string Password { get; init; } = string.Empty;
    public string ConfirmPassword { get; init; } = string.Empty;
    public DateOnly DateOfBirth { get; set; }
    public string Country { get; set; } = string.Empty;
}
