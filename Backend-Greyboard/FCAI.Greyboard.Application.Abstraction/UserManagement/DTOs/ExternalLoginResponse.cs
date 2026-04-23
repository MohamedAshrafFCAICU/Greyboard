using Greyboard.Application.Abstractions.UserManagement.DTOs;

namespace FCAI.Greyboard.Application.Abstraction.UserManagement.DTOs;

public class ExternalLoginResponse : LoginResponse
{
    public bool IsNewUser { get; set; }
}
