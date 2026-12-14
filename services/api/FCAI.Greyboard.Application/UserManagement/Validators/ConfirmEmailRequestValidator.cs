using System.Text.RegularExpressions;
using FluentValidation;
using Greyboard.Application.Abstractions.UserManagement.DTOs;

namespace FCAI.Greyboard.Application.UserManagement.Validators
{
    public class ConfirmEmailRequestValidator : AbstractValidator<ConfirmEmailRequest>
    {
        private static readonly Regex SixDigitOtpRegex = new(@"^\d{6}$", RegexOptions.Compiled);

        public ConfirmEmailRequestValidator()
        {
            RuleFor(x => x.Code)
                .NotEmpty().WithMessage("Confirmation code is required.")
                .Must(code => !string.IsNullOrWhiteSpace(code) &&
                              (Guid.TryParse(code.Trim(), out _) || SixDigitOtpRegex.IsMatch(code.Trim())))
                .WithMessage("Confirmation code must be a valid verification link code or a 6-digit OTP.");

            RuleFor(x => x)
                .Must(x => !string.IsNullOrWhiteSpace(x.Email) || !string.IsNullOrWhiteSpace(x.UsernameOrEmail))
                .When(x => !string.IsNullOrWhiteSpace(x.Code) && SixDigitOtpRegex.IsMatch(x.Code.Trim()))
                .WithMessage("Email or username is required when confirming with a 6-digit OTP.");
        }
    }
}
