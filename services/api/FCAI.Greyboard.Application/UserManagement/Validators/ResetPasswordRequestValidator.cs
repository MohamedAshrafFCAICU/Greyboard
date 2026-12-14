using System.Text.RegularExpressions;
using FluentValidation;
using Greyboard.Application.Abstractions.UserManagement.DTOs;

namespace FCAI.Greyboard.Application.UserManagement.Validators;

public class ResetPasswordRequestValidator : AbstractValidator<ResetPasswordRequest>
{
    private static readonly Regex SixDigitOtpRegex = new(@"^\d{6}$", RegexOptions.Compiled);

    public ResetPasswordRequestValidator()
    {
        RuleFor(x => x.Code)
            .NotEmpty().WithMessage("Reset code is required.")
            .Must(code => !string.IsNullOrWhiteSpace(code) &&
                          (Guid.TryParse(code.Trim(), out _) || SixDigitOtpRegex.IsMatch(code.Trim())))
            .WithMessage("Reset code must be a valid reset link code or a 6-digit OTP.");

        RuleFor(x => x)
            .Must(x => !string.IsNullOrWhiteSpace(x.Email) || !string.IsNullOrWhiteSpace(x.UsernameOrEmail))
            .When(x => !string.IsNullOrWhiteSpace(x.Code) && SixDigitOtpRegex.IsMatch(x.Code.Trim()))
            .WithMessage("Email or username is required when resetting password with a 6-digit OTP.");

        RuleFor(x => x.NewPassword)
            .NotEmpty().WithMessage("New password is required.")
            .MinimumLength(8).WithMessage("Password must be at least 8 characters.")
            .Matches(@"[A-Z]").WithMessage("Password must contain at least one uppercase letter.")
            .Matches(@"[0-9]").WithMessage("Password must contain at least one number.")
            .Matches(@"[^a-zA-Z0-9]").WithMessage("Password must contain at least one special character.");

        RuleFor(x => x.ConfirmNewPassword)
            .NotEmpty().WithMessage("Confirm new password is required.")
            .Equal(x => x.NewPassword).WithMessage("Confirm new password must match the new password.");
    }
}
