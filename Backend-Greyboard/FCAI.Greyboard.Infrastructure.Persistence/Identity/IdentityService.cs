using System.IdentityModel.Tokens.Jwt;
using System.Security.Claims;
using System.Security.Cryptography;
using System.Text;
using Greyboard.Application.Abstractions.Admin.Services;
using Greyboard.Application.Abstractions.SharedKernel.Constants;
using Greyboard.Application.Abstractions.UserManagement.DTOs;
using Greyboard.Application.Abstractions.UserManagement.Services;
using Greyboard.Application.SharedKernel.Exceptions;
using Greyboard.Domain.Entities.Admin.Enums;
using Greyboard.Domain.Entities.Notifications;
using Greyboard.Domain.Entities.Notifications.Enums;
using Greyboard.Domain.Entities.UserManagement;
using Greyboard.Domain.Entities.UserManagement.Enums;
using Greyboard.Domain.SharedKernel.Interfaces;
using FCAI.Greyboard.Application.Abstraction.SharedKernel.Services;
using FCAI.Greyboard.Application.Abstraction.UserManagement.DTOs;
using FCAI.Greyboard.Application.Abstraction.UserManagement.Services;
using Greyboard.Infrastructure.SharedKernel.Email;
using Microsoft.AspNetCore.Identity;
using Microsoft.Extensions.Logging;
using Microsoft.Extensions.Options;
using Microsoft.EntityFrameworkCore;
using Microsoft.IdentityModel.Tokens;
using UAParser;

namespace Greyboard.Infrastructure.Persistence.Identity;

public class IdentityService : IIdentityService
{
    private readonly UserManager<ApplicationUser> _userManager;
    private readonly IEmailService _emailService;
    private readonly IFileStorageService _fileStorageService;
    private readonly IUnitOfWork _unitOfWork;
    private readonly EmailSettings _emailSettings;
    private readonly JwtSettings _jwtSettings;
    private readonly ILogger<IdentityService> _logger;
    private readonly IAuditLogger _auditLogger;
    private readonly IEnumerable<IExternalAuthValidator> _externalAuthValidators;

    public IdentityService(
        UserManager<ApplicationUser> userManager,
        IEmailService emailService,
        IFileStorageService fileStorageService,
        IUnitOfWork unitOfWork,
        IOptions<EmailSettings> emailSettings,
        IOptions<JwtSettings> jwtSettings,
        ILogger<IdentityService> logger,
        IAuditLogger auditLogger,
        IEnumerable<IExternalAuthValidator> externalAuthValidators)
    {
        _userManager = userManager;
        _emailService = emailService;
        _fileStorageService = fileStorageService;
        _unitOfWork = unitOfWork;
        _emailSettings = emailSettings.Value;
        _jwtSettings = jwtSettings.Value;
        _logger = logger;
        _auditLogger = auditLogger;
        _externalAuthValidators = externalAuthValidators;
    }

    public async Task<RegisterUserResponse> RegisterUserAsync(RegisterUserRequest request, CancellationToken cancellationToken = default)
    {
        _logger.LogInformation("Processing registration for username: {Username}", request.Username);

        if (!string.IsNullOrWhiteSpace(request.PhoneNumber))
        {
            var existingUserWithPhone = await _userManager.Users
                .FirstOrDefaultAsync(u => u.PhoneNumber == request.PhoneNumber.Trim(), cancellationToken);

            if (existingUserWithPhone != null)
            {
                throw ConflictException.ForDuplicate("User", "phone number", request.PhoneNumber);
            }
        }

        var user = MapToApplicationUser(request);

        var createResult = await _userManager.CreateAsync(user, request.Password);

        if (!createResult.Succeeded)
        {
            HandleIdentityErrors(createResult.Errors, request);
        }

        await AssignDefaultRoleAsync(user);

        await SendConfirmationEmailAsync(user, cancellationToken);

        var response = new RegisterUserResponse
        {
            UserId = user.Id,
            Email = user.Email!,
            Username = user.UserName!,
            FullName = $"{user.FirstName} {user.LastName}",
            Message = "Registration successful. Please check your email to confirm your account."
        };

        _logger.LogInformation("User registered successfully. UserId: {UserId}, Username: {Username}", response.UserId, response.Username);

        return response;
    }

    public async Task<ConfirmEmailResponse> ConfirmEmailAsync(ConfirmEmailRequest request, CancellationToken cancellationToken = default)
    {
        if (!Guid.TryParse(request.Code, out var codeGuid))
            throw new BadRequestException("Invalid confirmation code format.");

        var tokenRepo = _unitOfWork.Repository<EmailVerificationToken, Guid>();

        var verificationToken = await tokenRepo.GetFirstOrDefaultAsync(
            t => t.Id == codeGuid && !t.IsUsed && t.ExpiresAt > DateTime.UtcNow,
            cancellationToken);

        if (verificationToken is null)
        {
            _logger.LogWarning("Invalid or expired confirmation code attempted: {Code}", request.Code);
            throw new BadRequestException(
                "Invalid or expired confirmation link. Please request a new confirmation email.");
        }

        var user = await _userManager.FindByIdAsync(verificationToken.UserId);
        if (user is null)
        {
            _logger.LogError("User {UserId} not found for verification token {TokenId}",
                verificationToken.UserId, verificationToken.Id);
            throw new NotFoundException("User", verificationToken.UserId);
        }

        if (user.EmailConfirmed)
        {
            return new ConfirmEmailResponse
            {
                UserId = user.Id.ToString(),
                Email = user.Email!,
                IsConfirmed = true,
                Message = "Email is already confirmed. You can log in."
            };
        }

        var result = await _userManager.ConfirmEmailAsync(user, verificationToken.Token);

        if (!result.Succeeded)
        {
            var errors = string.Join(", ", result.Errors.Select(e => e.Description));
            _logger.LogError("Email confirmation failed for user {UserId}. Errors: {Errors}",
                user.Id, errors);
            throw new BadRequestException(
                "Email confirmation failed. The link may have expired. Please request a new confirmation email.");
        }

        verificationToken.IsUsed = true;
        verificationToken.UsedAt = DateTime.UtcNow;
        tokenRepo.Update(verificationToken);
        await _unitOfWork.SaveChangesAsync(cancellationToken);

        _logger.LogInformation("Email confirmed successfully for user {UserId}, email {Email}",
            user.Id, user.Email);

        return new ConfirmEmailResponse
        {
            UserId = user.Id.ToString(),
            Email = user.Email!,
            IsConfirmed = true,
            Message = "Email confirmed successfully. You can now log in."
        };
    }

    public async Task<LoginResponse> LoginAsync(LoginRequest request, string? ipAddress, string? userAgent, CancellationToken cancellationToken = default)
    {
        _logger.LogInformation("Login attempt for username: {Username}", request.Username);

        var user = await _userManager.FindByNameAsync(request.Username);
        if (user is null)
        {
            _logger.LogWarning("Login failed - user not found: {Username}", request.Username);
            await TryRecordAuditLogAsync(Guid.Empty, request.Username, AuditAction.LoginFailed, AuditEntityType.User,
                request.Username, $"Login failed for unknown user '{request.Username}'", ipAddress, cancellationToken);
            throw UnauthorizedException.InvalidCredentials();
        }

        try
        {
            ValidateAccountState(user);
        }
        catch
        {
            await TryRecordAuditLogAsync(user.Id, GetDisplayName(user), AuditAction.LoginFailed, AuditEntityType.User,
                user.Id.ToString(), $"Login failed for '{user.UserName}' because the account is not active", ipAddress, cancellationToken);
            throw;
        }

        var isPasswordValid = await _userManager.CheckPasswordAsync(user, request.Password);
        if (!isPasswordValid)
        {
            await _userManager.AccessFailedAsync(user);
            _logger.LogWarning("Login failed - invalid password for user: {UserId}", user.Id);
            await TryRecordAuditLogAsync(user.Id, GetDisplayName(user), AuditAction.LoginFailed, AuditEntityType.User,
                user.Id.ToString(), $"Login failed for '{user.UserName}' due to invalid credentials", ipAddress, cancellationToken);
            throw UnauthorizedException.InvalidCredentials();
        }

        await _userManager.ResetAccessFailedCountAsync(user);

        var roles = await _userManager.GetRolesAsync(user);
        var primaryRole = roles.FirstOrDefault() ?? SystemConstants.Roles.User;

        var refreshToken = GenerateRefreshToken();
        var expiresAt = DateTime.UtcNow.AddDays(_jwtSettings.RefreshTokenExpirationDays);

        var session = CreateUserSession(user.Id, refreshToken, expiresAt, ipAddress, userAgent);
        var accessToken = GenerateAccessToken(user, roles, session.Id);

        var sessionRepo = _unitOfWork.Repository<UserSession, Guid>();
        await sessionRepo.AddAsync(session, cancellationToken);
        await _unitOfWork.SaveChangesAsync(cancellationToken);
        await TryRecordAuditLogAsync(user.Id, GetDisplayName(user), AuditAction.Login, AuditEntityType.Session,
            session.Id.ToString(), $"User '{user.UserName}' logged in", ipAddress, cancellationToken);

        _logger.LogInformation("User logged in successfully. UserId: {UserId}, SessionId: {SessionId}", user.Id, session.Id);

        return new LoginResponse
        {
            AccessToken = accessToken,
            RefreshToken = refreshToken,
            ExpiresAt = DateTime.UtcNow.AddMinutes(_jwtSettings.AccessTokenExpirationMinutes),
            UserFullName = $"{user.FirstName} {user.LastName}",
            Email = user.Email!,
            Role = primaryRole
        };
    }

    public async Task<ExternalLoginResponse> ExternalLoginAsync(ExternalLoginRequest request, string? ipAddress, string? userAgent, CancellationToken cancellationToken = default)
    {
        var validator = _externalAuthValidators.FirstOrDefault(v => v.Provider == request.Provider);
        if (validator == null)
            throw new InvalidOperationException($"External auth validator for provider '{request.Provider}' is not registered.");

        var authResult = await validator.ValidateAsync(request.Token, cancellationToken);
        if (!authResult.IsValid)
        {
            _logger.LogWarning("{Provider} SSO failed: {Error}", request.Provider, authResult.ErrorMessage);
            await TryRecordAuditLogAsync(Guid.Empty, request.Provider.ToString(), AuditAction.LoginFailed, AuditEntityType.User,
                request.Provider.ToString(), $"{request.Provider} SSO login failed: {authResult.ErrorMessage}", ipAddress, cancellationToken);
            throw new UnauthorizedException(authResult.ErrorMessage ?? $"Invalid {request.Provider} token.");
        }

        var isNewUser = false;
        var user = await _userManager.FindByEmailAsync(authResult.Email);


        if (user != null && user.PasswordHash == null)
            isNewUser = true;


        if (user == null)
        {
            isNewUser = true;
            user = new ApplicationUser
            {
                UserName = authResult.Email,
                Email = authResult.Email,
                FirstName = authResult.FirstName,
                LastName = authResult.LastName,
                EmailConfirmed = true,
                CreatedOn = DateTime.UtcNow
            };

            var createResult = await _userManager.CreateAsync(user);
            if (!createResult.Succeeded)
            {
                var errors = string.Join(", ", createResult.Errors.Select(e => e.Description));
                _logger.LogError("Failed to create user from {Provider} SSO. Errors: {Errors}", request.Provider, errors);
                throw new BadRequestException($"Failed to register user via {request.Provider} SSO.");
            }

            await AssignDefaultRoleAsync(user);
        }
        else
        {
            ValidateAccountState(user);
        }



        var roles = await _userManager.GetRolesAsync(user);
        var primaryRole = roles.FirstOrDefault() ?? SystemConstants.Roles.User;

        var refreshToken = GenerateRefreshToken();
        var expiresAt = DateTime.UtcNow.AddDays(_jwtSettings.RefreshTokenExpirationDays);

        var session = CreateUserSession(user.Id, refreshToken, expiresAt, ipAddress, userAgent);
        var accessToken = GenerateAccessToken(user, roles, session.Id);

        var sessionRepo = _unitOfWork.Repository<UserSession, Guid>();
        await sessionRepo.AddAsync(session, cancellationToken);
        await _unitOfWork.SaveChangesAsync(cancellationToken);
        await TryRecordAuditLogAsync(user.Id, GetDisplayName(user), AuditAction.Login, AuditEntityType.Session,
            session.Id.ToString(), $"User '{user.UserName}' logged in via {request.Provider}", ipAddress, cancellationToken);

        _logger.LogInformation("User logged in via {Provider} SSO successfully. UserId: {UserId}, SessionId: {SessionId}", request.Provider, user.Id, session.Id);

        return new ExternalLoginResponse
        {
            AccessToken = accessToken,
            RefreshToken = refreshToken,
            ExpiresAt = DateTime.UtcNow.AddMinutes(_jwtSettings.AccessTokenExpirationMinutes),
            UserFullName = $"{user.FirstName} {user.LastName}",
            Email = user.Email!,
            Role = primaryRole,
            IsNewUser = isNewUser
        };
    }

    public async Task<LoginResponse> RefreshTokenAsync(string refreshToken, string? ipAddress, string? userAgent, CancellationToken cancellationToken = default)
    {
        var sessionRepo = _unitOfWork.Repository<UserSession, Guid>();

        var session = await sessionRepo.GetFirstOrDefaultAsync(
            s => s.RefreshToken == refreshToken && s.SessionStatus == SessionStatus.Active,
            cancellationToken);

        if (session is null)
        {
            _logger.LogWarning("Refresh token not found or session inactive");
            throw UnauthorizedException.InvalidToken();
        }

        if (session.ExpiresAt <= DateTime.UtcNow)
        {
            session.SessionStatus = SessionStatus.Expired;
            session.LogoutReason = LogoutReason.TokenExpired;
            sessionRepo.Update(session);
            await _unitOfWork.SaveChangesAsync(cancellationToken);

            _logger.LogWarning("Refresh token expired for session: {SessionId}", session.Id);
            throw UnauthorizedException.SessionExpired();
        }

        var user = await _userManager.FindByIdAsync(session.UserId.ToString());
        if (user is null)
        {
            _logger.LogError("User {UserId} not found for session {SessionId}", session.UserId, session.Id);
            throw new NotFoundException("User", session.UserId.ToString());
        }

        var roles = await _userManager.GetRolesAsync(user);
        var primaryRole = roles.FirstOrDefault() ?? SystemConstants.Roles.User;

        ValidateAccountState(user);

        var newAccessToken = GenerateAccessToken(user, roles, session.Id);
        var newRefreshToken = GenerateRefreshToken();

        session.RefreshToken = newRefreshToken;
        session.ExpiresAt = DateTime.UtcNow.AddDays(_jwtSettings.RefreshTokenExpirationDays);
        UpdateSessionDeviceInfo(session, ipAddress, userAgent);
        sessionRepo.Update(session);
        await _unitOfWork.SaveChangesAsync(cancellationToken);

        _logger.LogInformation("Token refreshed for user: {UserId}, session: {SessionId}", user.Id, session.Id);

        return new LoginResponse
        {
            AccessToken = newAccessToken,
            RefreshToken = newRefreshToken,
            ExpiresAt = DateTime.UtcNow.AddMinutes(_jwtSettings.AccessTokenExpirationMinutes),
            UserFullName = $"{user.FirstName} {user.LastName}",
            Email = user.Email!,
            Role = primaryRole
        };
    }

    public async Task LogoutAsync(LogoutRequest request, CancellationToken cancellationToken = default)
    {
        var sessionRepo = _unitOfWork.Repository<UserSession, Guid>();
        
        var session = await sessionRepo.GetFirstOrDefaultAsync(
            s => s.RefreshToken == request.RefreshToken && s.SessionStatus == SessionStatus.Active, 
            cancellationToken);

        if (session is null)
        {
            _logger.LogWarning("Logout attempted with invalid or already revoked refresh token.");
            throw new BadRequestException("Invalid session.");
        }

        session.SessionStatus = SessionStatus.LoggedOut;
        session.LogoutAt = DateTime.UtcNow;
        session.LogoutReason = LogoutReason.UserInitiated;

        sessionRepo.Update(session);
        await _unitOfWork.SaveChangesAsync(cancellationToken);
        await TryRecordAuditLogAsync(session.UserId, "User", AuditAction.Logout, AuditEntityType.Session,
            session.Id.ToString(), "User logged out", session.IpAddress, cancellationToken);

        _logger.LogInformation("User {UserId} logged out successfully. SessionId: {SessionId}", session.UserId, session.Id);
    }

    public async Task<UserProfileResponse> GetUserProfileAsync(Guid userId, CancellationToken cancellationToken = default)
    {
        _logger.LogInformation("Retrieving profile for user {UserId}", userId);

        var user = await _userManager.FindByIdAsync(userId.ToString());

        if (user is null)
        {
            _logger.LogWarning("User profile not found for UserId: {UserId}", userId);
            throw new NotFoundException("User", userId);
        }

        _logger.LogInformation("Profile retrieved successfully for user {UserId}", userId);

        return MapToUserProfileResponse(user);
    }

    public async Task<UserProfileResponse> UpdateUserProfileAsync(Guid userId, UpdateUserProfileRequest request, CancellationToken cancellationToken = default)
    {
        _logger.LogInformation("Updating profile for user {UserId}", userId);

        var user = await _userManager.FindByIdAsync(userId.ToString());

        if (user is null)
        {
            _logger.LogWarning("User not found for profile update. UserId: {UserId}", userId);
            throw new NotFoundException("User", userId);
        }

        await ValidatePhoneNumberUniqueness(request.PhoneNumber, user.Id, cancellationToken);

        ApplyProfileUpdates(user, request);

        var updateResult = await _userManager.UpdateAsync(user);

        if (!updateResult.Succeeded)
        {
            var errors = string.Join(", ", updateResult.Errors.Select(e => e.Description));
            _logger.LogError("Profile update failed for user {UserId}. Errors: {Errors}", userId, errors);
            throw new BadRequestException($"Profile update failed: {errors}");
        }

        _logger.LogInformation("Profile updated successfully for user {UserId}", userId);

        return MapToUserProfileResponse(user);
    }

    public async Task<ChangeEmailResponse> RequestEmailChangeAsync(Guid userId, ChangeEmailRequest request, CancellationToken cancellationToken = default)
    {
        _logger.LogInformation("Processing email change request for user {UserId}", userId);

        var user = await _userManager.FindByIdAsync(userId.ToString());
        if (user is null)
            throw new NotFoundException("User", userId);

        var newEmail = request.NewEmail.Trim().ToLowerInvariant();

        if (string.Equals(user.Email, newEmail, StringComparison.OrdinalIgnoreCase))
            throw new BadRequestException("The new email address is the same as your current email.");

        var existingUser = await _userManager.FindByEmailAsync(newEmail);
        if (existingUser is not null)
            throw ConflictException.ForDuplicateEmail(newEmail);

        var token = await _userManager.GenerateChangeEmailTokenAsync(user, newEmail);

        var verificationToken = new EmailVerificationToken
        {
            UserId = user.Id.ToString(),
            Token = token,
            NewEmail = newEmail,
            ExpiresAt = DateTime.UtcNow.AddHours(_emailSettings.ConfirmationTokenExpirationHours),
            IsUsed = false
        };

        var tokenRepo = _unitOfWork.Repository<EmailVerificationToken, Guid>();
        await tokenRepo.AddAsync(verificationToken, cancellationToken);
        await _unitOfWork.SaveChangesAsync(cancellationToken);

        await SendEmailChangeVerificationAsync(user, newEmail, verificationToken.Id.ToString("N"), cancellationToken);

        _logger.LogInformation("Email change verification sent to {NewEmail} for user {UserId}", newEmail, userId);

        return new ChangeEmailResponse
        {
            Message = "A verification email has been sent to your new email address. Please check your inbox to confirm the change."
        };
    }

    public async Task<ChangeEmailResponse> ConfirmEmailChangeAsync(ConfirmEmailChangeRequest request, CancellationToken cancellationToken = default)
    {
        _logger.LogInformation("Processing email change confirmation");

        if (!Guid.TryParse(request.Code, out var codeGuid))
            throw new BadRequestException("Invalid confirmation code format.");

        return await _unitOfWork.ExecuteInTransactionAsync(async (ct) =>
        {
            var tokenRepo = _unitOfWork.Repository<EmailVerificationToken, Guid>();

            var verificationToken = await tokenRepo.GetFirstOrDefaultAsync(
                t => t.Id == codeGuid && !t.IsUsed && t.ExpiresAt > DateTime.UtcNow && t.NewEmail != null,
                ct);

            if (verificationToken is null)
            {
                _logger.LogWarning("Invalid or expired email change code attempted: {Code}", request.Code);
                throw new BadRequestException("Invalid or expired confirmation code. Please request a new email change.");
            }

            var user = await _userManager.FindByIdAsync(verificationToken.UserId.ToString());
            if (user is null)
                throw new NotFoundException("User");

            var result = await _userManager.ChangeEmailAsync(user, verificationToken.NewEmail!, verificationToken.Token);

            if (!result.Succeeded)
            {
                var errors = string.Join(", ", result.Errors.Select(e => e.Description));
                _logger.LogError("Email change failed. Errors: {Errors}", errors);
                throw new BadRequestException("Email change failed. The confirmation code may have expired. Please request a new email change.");
            }

            var utcNow = DateTime.UtcNow;
            verificationToken.IsUsed = true;
            verificationToken.UsedAt = utcNow;
            user.LastModifiedOn = utcNow;

            await _userManager.UpdateAsync(user);
            tokenRepo.Update(verificationToken);

            _logger.LogInformation("Email changed successfully for user {UserId}", user.Id);

            return new ChangeEmailResponse
            {
                Message = "Your email address has been changed successfully."
            };
        }, cancellationToken);
    }

    public async Task<UserProfileResponse> UploadProfilePictureAsync(Guid userId, Stream fileStream, string fileName, string contentType, long fileSize, CancellationToken cancellationToken = default)
    {
        _logger.LogInformation("Uploading profile picture for user {UserId}", userId);

        var user = await _userManager.FindByIdAsync(userId.ToString());
        if (user is null)
            throw new NotFoundException("User", userId);

        ValidateProfilePicture(fileName, fileSize);

        if (!string.IsNullOrEmpty(user.PictureUrl))
        {
            await _fileStorageService.DeleteFileAsync(user.PictureUrl, cancellationToken);
        }

        var storageResult = await _fileStorageService.SaveFileAsync(
            fileStream,
            fileName,
            SystemConstants.FileStorage.ProfilePicturesContainer,
            new FileStorageOptions
            {
                ContentType = contentType,
                GenerateUniqueName = true,
                SubFolder = userId.ToString()
            },
            cancellationToken);

        if (!storageResult.Success)
        {
            _logger.LogError("Failed to save profile picture for user {UserId}: {Error}", userId, storageResult.ErrorMessage);
            throw new BadRequestException($"Failed to upload profile picture: {storageResult.ErrorMessage}");
        }

        user.PictureUrl = storageResult.Url;
        user.LastModifiedOn = DateTime.UtcNow;

        await _userManager.UpdateAsync(user);

        _logger.LogInformation("Profile picture uploaded successfully for user {UserId}", userId);

        return MapToUserProfileResponse(user);
    }

    public async Task<UserProfileResponse> DeleteProfilePictureAsync(Guid userId, CancellationToken cancellationToken = default)
    {
        _logger.LogInformation("Deleting profile picture for user {UserId}", userId);

        var user = await _userManager.FindByIdAsync(userId.ToString());
        if (user is null)
            throw new NotFoundException("User", userId);

        if (string.IsNullOrEmpty(user.PictureUrl))
            throw new BadRequestException("No profile picture to delete.");

        await _fileStorageService.DeleteFileAsync(user.PictureUrl, cancellationToken);

        user.PictureUrl = null;
        user.LastModifiedOn = DateTime.UtcNow;

        await _userManager.UpdateAsync(user);

        _logger.LogInformation("Profile picture deleted successfully for user {UserId}", userId);

        return MapToUserProfileResponse(user);
    }

    public async Task<ChangePasswordResponse> ChangePasswordAsync(Guid userId, ChangePasswordRequest request, CancellationToken cancellationToken = default)
    {
        _logger.LogInformation("Processing password change for user {UserId}", userId);

        var user = await _userManager.FindByIdAsync(userId.ToString());
        if (user is null)
            throw new NotFoundException("User", userId);

        if (!await _userManager.HasPasswordAsync(user))
        {
            _logger.LogWarning("User {UserId} attempted to change password but uses external login", userId);
            throw new BadRequestException("Your account uses external login (Google/Microsoft). Password change is not available. Please manage your password through your external provider.");
        }

        var isCurrentPasswordValid = await _userManager.CheckPasswordAsync(user, request.CurrentPassword);
        if (!isCurrentPasswordValid)
        {
            _logger.LogWarning("Invalid current password provided by user {UserId}", userId);
            throw new BadRequestException("The current password is incorrect.");
        }

        var result = await _userManager.ChangePasswordAsync(user, request.CurrentPassword, request.NewPassword);

        if (!result.Succeeded)
        {
            var errors = string.Join(", ", result.Errors.Select(e => e.Description));
            _logger.LogError("Password change failed for user {UserId}. Errors: {Errors}", userId, errors);
            throw new BadRequestException($"Password change failed: {errors}");
        }

        user.LastModifiedOn = DateTime.UtcNow;
        await _userManager.UpdateAsync(user);

        _logger.LogInformation("Password changed successfully for user {UserId}", userId);

        return new ChangePasswordResponse
        {
            Message = "Your password has been changed successfully."
        };
    }

    public async Task<ForgotPasswordResponse> ForgotPasswordAsync(ForgotPasswordRequest request, CancellationToken cancellationToken = default)
    {
        _logger.LogInformation("Processing forgot password request for email {Email}", request.Email);

        var user = await _userManager.FindByEmailAsync(request.Email.Trim());

        if (user is null)
        {
            _logger.LogWarning("Forgot password requested for non-existent email: {Email}", request.Email);
            return new ForgotPasswordResponse
            {
                Message = "If an account with this email exists, a password reset link has been sent."
            };
        }

        if (!await _userManager.HasPasswordAsync(user))
        {
            _logger.LogWarning("Forgot password requested for SSO account: {Email}", request.Email);
            return new ForgotPasswordResponse
            {
                Message = "If an account with this email exists, a password reset link has been sent."
            };
        }

        var token = await _userManager.GeneratePasswordResetTokenAsync(user);

        var verificationToken = new EmailVerificationToken
        {
            UserId = user.Id.ToString(),
            Token = token,
            ExpiresAt = DateTime.UtcNow.AddHours(_emailSettings.ConfirmationTokenExpirationHours),
            IsUsed = false
        };

        var tokenRepo = _unitOfWork.Repository<EmailVerificationToken, Guid>();
        await tokenRepo.AddAsync(verificationToken, cancellationToken);
        await _unitOfWork.SaveChangesAsync(cancellationToken);

        await SendPasswordResetEmailAsync(user, verificationToken.Id.ToString("N"), cancellationToken);

        _logger.LogInformation("Password reset email sent to {Email} for user {UserId}", user.Email, user.Id);

        return new ForgotPasswordResponse
        {
            Message = "If an account with this email exists, a password reset link has been sent."
        };
    }

    public async Task<ForgotPasswordResponse> ResetPasswordAsync(ResetPasswordRequest request, CancellationToken cancellationToken = default)
    {
        _logger.LogInformation("Processing password reset");

        if (!Guid.TryParse(request.Code, out var codeGuid))
            throw new BadRequestException("Invalid reset code format.");

        var tokenRepo = _unitOfWork.Repository<EmailVerificationToken, Guid>();

        var verificationToken = await tokenRepo.GetFirstOrDefaultAsync(
            t => t.Id == codeGuid && !t.IsUsed && t.ExpiresAt > DateTime.UtcNow,
            cancellationToken);

        if (verificationToken is null)
        {
            _logger.LogWarning("Invalid or expired password reset code: {Code}", request.Code);
            throw new BadRequestException("Invalid or expired reset code. Please request a new password reset.");
        }

        var user = await _userManager.FindByIdAsync(verificationToken.UserId);
        if (user is null)
            throw new NotFoundException("User", verificationToken.UserId);

        var result = await _userManager.ResetPasswordAsync(user, verificationToken.Token, request.NewPassword);

        if (!result.Succeeded)
        {
            var errors = string.Join(", ", result.Errors.Select(e => e.Description));
            _logger.LogError("Password reset failed for user {UserId}. Errors: {Errors}", user.Id, errors);
            throw new BadRequestException($"Password reset failed: {errors}");
        }

        verificationToken.IsUsed = true;
        verificationToken.UsedAt = DateTime.UtcNow;
        tokenRepo.Update(verificationToken);
        user.LastModifiedOn = DateTime.UtcNow;

        await _userManager.UpdateAsync(user);
        await _unitOfWork.SaveChangesAsync(cancellationToken);

        _logger.LogInformation("Password reset successfully for user {UserId}", user.Id);

        return new ForgotPasswordResponse
        {
            Message = "Your password has been reset successfully. You can now sign in with your new password."
        };
    }

    public async Task<LoginResponse> CompleteProfileAsync(Guid userId, CompleteProfileRequest request, CancellationToken cancellationToken = default)
    {
        _logger.LogInformation("Completing profile for user {UserId}", userId);

        var user = await _userManager.FindByIdAsync(userId.ToString());
        if (user is null)
        {
            _logger.LogWarning("User not found for complete profile. UserId: {UserId}", userId);
            throw new NotFoundException("User", userId);
        }

        if (user.UserName != request.Username)
        {
            var existingUserWithUsername = await _userManager.FindByNameAsync(request.Username);
            if (existingUserWithUsername != null && existingUserWithUsername.Id != user.Id)
            {
                throw ConflictException.ForDuplicate("User", "username", request.Username);
            }
            
            var setUserNameResult = await _userManager.SetUserNameAsync(user, request.Username);
            if (!setUserNameResult.Succeeded)
            {
                var errors = string.Join(", ", setUserNameResult.Errors.Select(e => e.Description));
                throw new BadRequestException($"Failed to update username: {errors}");
            }
        }

        user.DateOfBirth = request.DateOfBirth;
        user.Country = request.Country?.Trim() ?? string.Empty;
        user.LastModifiedOn = DateTime.UtcNow;

        var updateResult = await _userManager.UpdateAsync(user);
        if (!updateResult.Succeeded)
        {
            var errors = string.Join(", ", updateResult.Errors.Select(e => e.Description));
            throw new BadRequestException($"Profile completion failed: {errors}");
        }

        var hasPassword = await _userManager.HasPasswordAsync(user);
        if (!hasPassword && !string.IsNullOrWhiteSpace(request.Password))
        {
            var addPasswordResult = await _userManager.AddPasswordAsync(user, request.Password);
            if (!addPasswordResult.Succeeded)
            {
                var errors = string.Join(", ", addPasswordResult.Errors.Select(e => e.Description));
                throw new BadRequestException($"Failed to set password: {errors}");
            }
        }

        var sessionRepo = _unitOfWork.Repository<UserSession, Guid>();
        var activeSessions = await sessionRepo.GetAsync(
            s => s.UserId == userId && s.SessionStatus == SessionStatus.Active, 
            cancellationToken);

        var activeSession = activeSessions.OrderByDescending(s => s.CreatedOn).FirstOrDefault();

        if (activeSession is null)
        {
            throw new UnauthorizedException("No active session found. Please log in again.");
        }

        var roles = await _userManager.GetRolesAsync(user);
        var primaryRole = roles.FirstOrDefault() ?? SystemConstants.Roles.User;

        var accessToken = GenerateAccessToken(user, roles, activeSession.Id);

        return new LoginResponse
        {
            AccessToken = accessToken,
            RefreshToken = activeSession.RefreshToken,
            ExpiresAt = DateTime.UtcNow.AddMinutes(_jwtSettings.AccessTokenExpirationMinutes),
            UserFullName = $"{user.FirstName} {user.LastName}",
            Email = user.Email!,
            Role = primaryRole
        };
    }

    private void ValidateAccountState(ApplicationUser user)
    {
        if (!user.EmailConfirmed)
        {
            throw new BadRequestException("Email is not confirmed. Please confirm your email before logging in.");
        }

        if (user.LockoutEnd.HasValue && user.LockoutEnd > DateTimeOffset.UtcNow)
        {
            _logger.LogWarning("Login attempt for locked account: {UserId}", user.Id);
            throw new UnauthorizedException("Account is locked. Please try again later.");
        }
    }

    private string GenerateAccessToken(ApplicationUser user, IList<string> roles, Guid sessionId)
    {
        var claims = new List<Claim>
        {
            new(SystemConstants.ClaimTypes.UserId, user.Id.ToString()),
            new(SystemConstants.ClaimTypes.SessionId, sessionId.ToString()),
            new(SystemConstants.ClaimTypes.UserName, user.UserName!),
            new(SystemConstants.ClaimTypes.UserFullName, $"{user.FirstName} {user.LastName}"),
            new(SystemConstants.ClaimTypes.Email, user.Email!),
            new(JwtRegisteredClaimNames.Jti, Guid.NewGuid().ToString()),
            new(JwtRegisteredClaimNames.Iat, DateTimeOffset.UtcNow.ToUnixTimeSeconds().ToString(), ClaimValueTypes.Integer64)
        };

        foreach (var role in roles)
        {
            claims.Add(new Claim(SystemConstants.ClaimTypes.Role, role));
        }

        var key = new SymmetricSecurityKey(Encoding.UTF8.GetBytes(_jwtSettings.SecretKey));
        var credentials = new SigningCredentials(key, SecurityAlgorithms.HmacSha256);

        var token = new JwtSecurityToken(
            issuer: _jwtSettings.Issuer,
            audience: _jwtSettings.Audience,
            claims: claims,
            expires: DateTime.UtcNow.AddMinutes(_jwtSettings.AccessTokenExpirationMinutes),
            signingCredentials: credentials);

        return new JwtSecurityTokenHandler().WriteToken(token);
    }

    private async Task TryRecordAuditLogAsync(Guid userId, string userName, AuditAction action, AuditEntityType entityType,
        string? entityId, string description, string? ipAddress, CancellationToken cancellationToken)
    {
        try
        {
            await _auditLogger.RecordAuditLogAsync(userId, userName, action, entityType,
                entityId, description, ipAddress: ipAddress, cancellationToken: cancellationToken);
        }
        catch (Exception ex)
        {
            _logger.LogError(ex, "Failed to record audit log for action {AuditAction}", action);
        }
    }

    private static string GetDisplayName(ApplicationUser user)
    {
        var fullName = $"{user.FirstName} {user.LastName}".Trim();
        return string.IsNullOrWhiteSpace(fullName) ? user.UserName ?? user.Email ?? user.Id.ToString() : fullName;
    }

    private static string GenerateRefreshToken()
    {
        var randomBytes = new byte[64];
        using var rng = RandomNumberGenerator.Create();
        rng.GetBytes(randomBytes);
        return Convert.ToBase64String(randomBytes);
    }

    private UserSession CreateUserSession(Guid userId, string refreshToken, DateTime expiresAt, string? ipAddress, string? userAgent)
    {
        string? deviceOs = null;
        string? deviceType = null;
        string? browserName = null;
        string? browserVersion = null;

        if (!string.IsNullOrWhiteSpace(userAgent))
        {
            try
            {
                var parser = Parser.GetDefault();
                var clientInfo = parser.Parse(userAgent);

                browserName = clientInfo.UA.Family;
                browserVersion = $"{clientInfo.UA.Major}.{clientInfo.UA.Minor}";
                deviceOs = $"{clientInfo.OS.Family} {clientInfo.OS.Major}".Trim();
                deviceType = clientInfo.Device.Family;
            }
            catch
            {
            }
        }

        return UserSession.Create(
            userId,
            refreshToken,
            expiresAt,
            ipAddress,
            userAgent,
            deviceOs,
            deviceType,
            browserName,
            browserVersion);
    }

    private static void ParseAndSetDeviceInfo(UserSession session, string? userAgent)
    {
        if (string.IsNullOrWhiteSpace(userAgent))
            return;

        try
        {
            var parser = Parser.GetDefault();
            var clientInfo = parser.Parse(userAgent);

            session.BrowserName = clientInfo.UA.Family;
            session.BrowserVersion = $"{clientInfo.UA.Major}.{clientInfo.UA.Minor}";
            session.DeviceOs = $"{clientInfo.OS.Family} {clientInfo.OS.Major}".Trim();
            session.DeviceType = clientInfo.Device.Family;
        }
        catch
        {
        }
    }

    private static void UpdateSessionDeviceInfo(UserSession session, string? ipAddress, string? userAgent)
    {
        if (!string.IsNullOrWhiteSpace(ipAddress))
            session.IpAddress = ipAddress;

        if (!string.IsNullOrWhiteSpace(userAgent))
        {
            session.UserAgent = userAgent;
            ParseAndSetDeviceInfo(session, userAgent);
        }
    }

    private static ApplicationUser MapToApplicationUser(RegisterUserRequest request)
    {
        return new ApplicationUser
        {
            FirstName = request.FirstName.Trim(),
            LastName = request.LastName.Trim(),
            UserName = request.Username.Trim(),
            Email = request.Email.Trim().ToLowerInvariant(),
            Title = request.Title?.Trim(),
            PhoneNumber = request.PhoneNumber?.Trim(),
            DateOfBirth = request.DateOfBirth,
            Country = request.Country.Trim(),
            CreatedOn = DateTime.UtcNow
        };
    }

    private static void HandleIdentityErrors(IEnumerable<IdentityError> errors, RegisterUserRequest request)
    {
        var errorList = errors.ToList();

        var hasDuplicateUserName = errorList.Any(e => e.Code == "DuplicateUserName");
        var hasDuplicateEmail = errorList.Any(e => e.Code == "DuplicateEmail");

        if (hasDuplicateUserName && hasDuplicateEmail)
            throw ConflictException.ForDuplicate("User", "username and email", $"{request.Username}, {request.Email}");

        if (hasDuplicateUserName)
            throw ConflictException.ForDuplicate("User", "username", request.Username);

        if (hasDuplicateEmail)
            throw ConflictException.ForDuplicateEmail(request.Email);

        var validationErrors = errorList.Select(e => new Greyboard.Application.Abstractions.SharedKernel.DTOs.ValidationError(
            e.Code,
            e.Description
        ));

        throw new ValidationException(validationErrors);
    }

    private async Task AssignDefaultRoleAsync(ApplicationUser user)
    {
        var roleResult = await _userManager.AddToRoleAsync(user, SystemConstants.Roles.User);

        if (!roleResult.Succeeded)
        {
            _logger.LogWarning(
                "Failed to assign default role to user {UserId}. Errors: {Errors}",
                user.Id,
                string.Join(", ", roleResult.Errors.Select(e => e.Description)));
        }
    }

    private async Task SendConfirmationEmailAsync(ApplicationUser user, CancellationToken cancellationToken = default)
    {
        try
        {
            var token = await _userManager.GenerateEmailConfirmationTokenAsync(user);

            var verificationToken = new EmailVerificationToken
            {
                UserId = user.Id.ToString(),
                Token = token,
                ExpiresAt = DateTime.UtcNow.AddHours(_emailSettings.ConfirmationTokenExpirationHours),
                IsUsed = false
            };

            var tokenRepo = _unitOfWork.Repository<EmailVerificationToken, Guid>();
            await tokenRepo.AddAsync(verificationToken, cancellationToken);
            await _unitOfWork.SaveChangesAsync(cancellationToken);

            var shortCode = verificationToken.Id.ToString("N");
            var confirmationLink = $"{_emailSettings.ClientBaseUrl}/confirm-email?code={shortCode}";

            var emailMessage = new TemplatedEmailMessage
            {
                To = user.Email!,
                TemplateType = EmailTemplateType.EmailConfirmation,
                TemplateData = new Dictionary<string, object>
                {
                    ["UserName"] = $"{user.FirstName} {user.LastName}",
                    ["ConfirmationLink"] = confirmationLink
                }
            };

            await _emailService.SendTemplatedEmailAsync(emailMessage, cancellationToken);

            _logger.LogInformation(
                "Confirmation email sent to {Email} for user {UserId} with code {Code}",
                user.Email, user.Id, shortCode);
        }
        catch (Exception ex)
        {
            _logger.LogError(ex,
                "Failed to send confirmation email to {Email} for user {UserId}.",
                user.Email, user.Id);
        }
    }

    private static UserProfileResponse MapToUserProfileResponse(ApplicationUser user)
    {
        return new UserProfileResponse
        {
            UserId = user.Id,
            FirstName = user.FirstName,
            LastName = user.LastName,
            Email = user.Email ?? string.Empty,
            PhoneNumber = user.PhoneNumber,
            Country = user.Country,
            DateOfBirth = user.DateOfBirth,
            Title = user.Title,
            PictureUrl = user.PictureUrl
        };
    }

    private async Task ValidatePhoneNumberUniqueness(string? phoneNumber, Guid currentUserId, CancellationToken cancellationToken)
    {
        if (string.IsNullOrWhiteSpace(phoneNumber))
            return;

        var trimmedPhone = phoneNumber.Trim();

        var existingUser = await _userManager.Users
            .FirstOrDefaultAsync(u => u.PhoneNumber == trimmedPhone && u.Id != currentUserId, cancellationToken);

        if (existingUser is not null)
        {
            throw ConflictException.ForDuplicate("User", "phone number", trimmedPhone);
        }
    }

    private static void ApplyProfileUpdates(ApplicationUser user, UpdateUserProfileRequest request)
    {
        user.FirstName = request.FirstName.Trim();
        user.LastName = request.LastName.Trim();
        user.PhoneNumber = request.PhoneNumber?.Trim();
        user.Country = request.Country.Trim();
        user.DateOfBirth = request.DateOfBirth;
        user.Title = request.Title?.Trim();
        user.LastModifiedOn = DateTime.UtcNow;
    }

    private async Task SendEmailChangeVerificationAsync(ApplicationUser user, string newEmail, string shortCode, CancellationToken cancellationToken)
    {
        try
        {
            var confirmationLink = $"{_emailSettings.ClientBaseUrl}/confirm-email-change?code={shortCode}";

            var emailMessage = new TemplatedEmailMessage
            {
                To = newEmail,
                TemplateType = EmailTemplateType.EmailChange,
                TemplateData = new Dictionary<string, object>
                {
                    ["UserName"] = $"{user.FirstName} {user.LastName}",
                    ["ConfirmationLink"] = confirmationLink,
                    ["NewEmail"] = newEmail
                }
            };

            await _emailService.SendTemplatedEmailAsync(emailMessage, cancellationToken);
        }
        catch (Exception ex)
        {
            _logger.LogError(ex, "Failed to send email change verification to {NewEmail} for user {UserId}", newEmail, user.Id);
        }
    }

    private static void ValidateProfilePicture(string fileName, long fileSize)
    {
        var allowedExtensions = SystemConstants.AllowedFileExtensions.Images;
        var extension = Path.GetExtension(fileName).ToLowerInvariant();

        if (!allowedExtensions.Contains(extension))
        {
            throw new BadRequestException(
                $"Invalid file type '{extension}'. Allowed types: {string.Join(", ", allowedExtensions)}");
        }

        if (fileSize > SystemConstants.FileStorage.MaxProfilePictureSizeBytes)
        {
            var maxSizeMb = SystemConstants.FileStorage.MaxProfilePictureSizeBytes / (1024 * 1024);
            throw new BadRequestException($"File size exceeds the maximum allowed size of {maxSizeMb}MB.");
        }
    }

    private async Task SendPasswordResetEmailAsync(ApplicationUser user, string shortCode, CancellationToken cancellationToken)
    {
        try
        {
            var resetLink = $"{_emailSettings.ClientBaseUrl}/reset-password?code={shortCode}";

            var emailMessage = new TemplatedEmailMessage
            {
                To = user.Email!,
                TemplateType = EmailTemplateType.PasswordReset,
                TemplateData = new Dictionary<string, object>
                {
                    ["UserName"] = $"{user.FirstName} {user.LastName}",
                    ["ResetLink"] = resetLink
                }
            };

            await _emailService.SendTemplatedEmailAsync(emailMessage, cancellationToken);
        }
        catch (Exception ex)
        {
            _logger.LogError(ex, "Failed to send password reset email to {Email} for user {UserId}", user.Email, user.Id);
        }
    }

    public async Task<string?> GetUserEmailAsync(Guid userId, CancellationToken cancellationToken = default)
    {
        var user = await _userManager.FindByIdAsync(userId.ToString());
        return user?.Email;
    }
}
