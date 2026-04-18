using FCAI.Greyboard.Application.Abstraction.UserManagement.Enums;

namespace FCAI.Greyboard.Application.Abstraction.UserManagement.DTOs;

public class ExternalLoginRequest
{
    public ExternalAuthProvider Provider { get; set; }
    public string Token { get; set; } = string.Empty;
}
