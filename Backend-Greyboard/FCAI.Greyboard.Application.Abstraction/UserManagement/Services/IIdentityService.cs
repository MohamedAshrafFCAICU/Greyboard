using FCAI.Greyboard.Application.Abstraction.UserManagement.DTOs;
using Greyboard.Application.Abstractions.UserManagement.DTOs;

namespace Greyboard.Application.Abstractions.UserManagement.Services;

public interface IIdentityService
{
    Task<RegisterUserResponse> RegisterUserAsync(RegisterUserRequest request, CancellationToken cancellationToken = default);

    Task<ConfirmEmailResponse> ConfirmEmailAsync(ConfirmEmailRequest request, CancellationToken cancellationToken = default);
}
