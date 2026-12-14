using FluentValidation;
using Greyboard.Application.Abstractions.UserManagement.DTOs;

namespace FCAI.Greyboard.Application.UserManagement.Validators;

public class ResendConfirmationEmailRequestValidator : AbstractValidator<ResendConfirmationEmailRequest>
{
    public ResendConfirmationEmailRequestValidator()
    {
        RuleFor(x => x)
            .Must(x => !string.IsNullOrWhiteSpace(x.Email) || !string.IsNullOrWhiteSpace(x.UsernameOrEmail))
            .WithMessage("Email or username is required.");
    }
}
