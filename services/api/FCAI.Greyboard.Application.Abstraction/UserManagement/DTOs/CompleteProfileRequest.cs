using System;
using System.Collections.Generic;
using System.Linq;
using System.Text;
using System.Threading.Tasks;

namespace FCAI.Greyboard.Application.Abstraction.UserManagement.DTOs
{
    public record CompleteProfileRequest
    {
        public string Username { get; init; } = string.Empty;
        public string Password { get; init; } = string.Empty;
        public string ConfirmPassword { get; init; } = string.Empty;
        public DateOnly DateOfBirth { get; init; }
        public string Country { get; init; } = string.Empty;
    }
}
