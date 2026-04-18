namespace FCAI.Greyboard.Application.Abstraction.UserManagement.DTOs;

public class LogoutRequest
{
    public string RefreshToken { get; set; } = string.Empty;
}
