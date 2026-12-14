using FCAI.Greyboard.Application.Abstraction.UserManagement.DTOs;
using Greyboard.Application.Abstractions.UserManagement.DTOs;

namespace Greyboard.Application.Abstractions.UserManagement.Services;

public interface IIdentityService
{
    Task<RegisterUserResponse> RegisterUserAsync(RegisterUserRequest request, CancellationToken cancellationToken = default);

    Task<ConfirmEmailResponse> ConfirmEmailAsync(ConfirmEmailRequest request, CancellationToken cancellationToken = default);

    Task<ResendConfirmationEmailResponse> ResendConfirmationEmailAsync(ResendConfirmationEmailRequest request, CancellationToken cancellationToken = default);

    Task<LoginResponse> LoginAsync(LoginRequest request, string? ipAddress, string? userAgent, CancellationToken cancellationToken = default);

    Task<LoginResponse> RefreshTokenAsync(string refreshToken, string? ipAddress, string? userAgent, CancellationToken cancellationToken = default);

    Task<ExternalLoginResponse> ExternalLoginAsync(ExternalLoginRequest request, string? ipAddress, string? userAgent, CancellationToken cancellationToken = default);

    Task LogoutAsync(LogoutRequest request, CancellationToken cancellationToken = default);

    Task<UserProfileResponse> GetUserProfileAsync(Guid userId, CancellationToken cancellationToken = default);

    Task<UserProfileResponse> UpdateUserProfileAsync(Guid userId, UpdateUserProfileRequest request, CancellationToken cancellationToken = default);

    Task<LoginResponse> CompleteProfileAsync(Guid userId, CompleteProfileRequest request, CancellationToken cancellationToken = default);

    Task<ChangeEmailResponse> RequestEmailChangeAsync(Guid userId, ChangeEmailRequest request, CancellationToken cancellationToken = default);

    Task<ChangeEmailResponse> ConfirmEmailChangeAsync(ConfirmEmailChangeRequest request, CancellationToken cancellationToken = default);

    Task<UserProfileResponse> UploadProfilePictureAsync(Guid userId, Stream fileStream, string fileName, string contentType, long fileSize, CancellationToken cancellationToken = default);

    Task<UserProfileResponse> DeleteProfilePictureAsync(Guid userId, CancellationToken cancellationToken = default);

    Task<ChangePasswordResponse> ChangePasswordAsync(Guid userId, ChangePasswordRequest request, CancellationToken cancellationToken = default);

    Task<ForgotPasswordResponse> ForgotPasswordAsync(ForgotPasswordRequest request, CancellationToken cancellationToken = default);

    Task<ForgotPasswordResponse> ResetPasswordAsync(ResetPasswordRequest request, CancellationToken cancellationToken = default);

    Task<string?> GetUserEmailAsync(Guid userId, CancellationToken cancellationToken = default);
}
