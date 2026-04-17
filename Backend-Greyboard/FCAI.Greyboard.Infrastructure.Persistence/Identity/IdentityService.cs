using Greyboard.Application.Abstractions.SharedKernel.Constants;
using Greyboard.Application.Abstractions.UserManagement.DTOs;
using Greyboard.Application.Abstractions.UserManagement.Services;
using Greyboard.Application.SharedKernel.Exceptions;
using Greyboard.Domain.Entities.Notifications;
using Greyboard.Domain.Entities.Notifications.Enums;
using Greyboard.Domain.SharedKernel.Interfaces;
using FCAI.Greyboard.Application.Abstraction.SharedKernel.Services;
using Greyboard.Infrastructure.SharedKernel.Email;
using Microsoft.AspNetCore.Identity;
using Microsoft.Extensions.Logging;
using Microsoft.Extensions.Options;
using FCAI.Greyboard.Application.Abstraction.UserManagement.DTOs;
using Microsoft.EntityFrameworkCore;

namespace Greyboard.Infrastructure.Persistence.Identity;

public class IdentityService : IIdentityService
{
    private readonly UserManager<ApplicationUser> _userManager;
    private readonly IEmailService _emailService;
    private readonly IUnitOfWork _unitOfWork;
    private readonly EmailSettings _emailSettings;
    private readonly ILogger<IdentityService> _logger;

    public IdentityService(
        UserManager<ApplicationUser> userManager,
        IEmailService emailService,
        IUnitOfWork unitOfWork,
        IOptions<EmailSettings> emailSettings,
        ILogger<IdentityService> logger)
    {
        _userManager = userManager;
        _emailService = emailService;
        _unitOfWork = unitOfWork;
        _emailSettings = emailSettings.Value;
        _logger = logger;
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
