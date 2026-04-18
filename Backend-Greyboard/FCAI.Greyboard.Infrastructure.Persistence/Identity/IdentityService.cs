using System.IdentityModel.Tokens.Jwt;
using System.Security.Claims;
using System.Security.Cryptography;
using System.Text;
using Greyboard.Application.Abstractions.SharedKernel.Constants;
using Greyboard.Application.Abstractions.UserManagement.DTOs;
using Greyboard.Application.Abstractions.UserManagement.Services;
using Greyboard.Application.SharedKernel.Exceptions;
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
    private readonly IUnitOfWork _unitOfWork;
    private readonly EmailSettings _emailSettings;
    private readonly JwtSettings _jwtSettings;
    private readonly ILogger<IdentityService> _logger;
    private readonly IEnumerable<IExternalAuthValidator> _externalAuthValidators;

    public IdentityService(
        UserManager<ApplicationUser> userManager,
        IEmailService emailService,
        IUnitOfWork unitOfWork,
        IOptions<EmailSettings> emailSettings,
        IOptions<JwtSettings> jwtSettings,
        ILogger<IdentityService> logger,
        IEnumerable<IExternalAuthValidator> externalAuthValidators)
    {
        _userManager = userManager;
        _emailService = emailService;
        _unitOfWork = unitOfWork;
        _emailSettings = emailSettings.Value;
        _jwtSettings = jwtSettings.Value;
        _logger = logger;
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
            throw UnauthorizedException.InvalidCredentials();
        }

        ValidateAccountState(user);

        var isPasswordValid = await _userManager.CheckPasswordAsync(user, request.Password);
        if (!isPasswordValid)
        {
            await _userManager.AccessFailedAsync(user);
            _logger.LogWarning("Login failed - invalid password for user: {UserId}", user.Id);
            throw UnauthorizedException.InvalidCredentials();
        }

        await _userManager.ResetAccessFailedCountAsync(user);

        var roles = await _userManager.GetRolesAsync(user);
        var primaryRole = roles.FirstOrDefault() ?? SystemConstants.Roles.User;

        var accessToken = GenerateAccessToken(user, roles);
        var refreshToken = GenerateRefreshToken();
        var expiresAt = DateTime.UtcNow.AddDays(_jwtSettings.RefreshTokenExpirationDays);

        var session = CreateUserSession(user.Id, refreshToken, expiresAt, ipAddress, userAgent);

        var sessionRepo = _unitOfWork.Repository<UserSession, Guid>();
        await sessionRepo.AddAsync(session, cancellationToken);
        await _unitOfWork.SaveChangesAsync(cancellationToken);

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
            throw new UnauthorizedException(authResult.ErrorMessage ?? $"Invalid {request.Provider} token.");
        }

        var isNewUser = false;
        var user = await _userManager.FindByEmailAsync(authResult.Email);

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

        var accessToken = GenerateAccessToken(user, roles);
        var refreshToken = GenerateRefreshToken();
        var expiresAt = DateTime.UtcNow.AddDays(_jwtSettings.RefreshTokenExpirationDays);

        var session = CreateUserSession(user.Id, refreshToken, expiresAt, ipAddress, userAgent);

        var sessionRepo = _unitOfWork.Repository<UserSession, Guid>();
        await sessionRepo.AddAsync(session, cancellationToken);
        await _unitOfWork.SaveChangesAsync(cancellationToken);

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

        var newAccessToken = GenerateAccessToken(user, roles);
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

        _logger.LogInformation("User {UserId} logged out successfully. SessionId: {SessionId}", session.UserId, session.Id);
    }

    private void ValidateAccountState(ApplicationUser user)
    {
        if (!user.EmailConfirmed)
        {
            throw new BadRequestException("Email is not confirmed. Please confirm your email before logging in.");
        }

        if (user.LockoutEnabled && user.LockoutEnd.HasValue && user.LockoutEnd > DateTimeOffset.UtcNow)
        {
            _logger.LogWarning("Login attempt for locked account: {UserId}", user.Id);
            throw new UnauthorizedException("Account is locked. Please try again later.");
        }
    }

    private string GenerateAccessToken(ApplicationUser user, IList<string> roles)
    {
        var claims = new List<Claim>
        {
            new(SystemConstants.ClaimTypes.UserId, user.Id.ToString()),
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
            // swallow parsing failures — device info is best-effort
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

            var shortCode = verificationToken.Id.ToString("N"); // 32 hex chars, no hyphens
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
}
