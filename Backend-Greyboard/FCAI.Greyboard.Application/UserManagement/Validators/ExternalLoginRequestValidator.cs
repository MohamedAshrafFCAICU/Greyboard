using FCAI.Greyboard.Application.Abstraction.UserManagement.DTOs;
using FCAI.Greyboard.Application.Abstraction.UserManagement.Enums;
using FluentValidation;

namespace Greyboard.Application.UserManagement.Validators;

public class ExternalLoginRequestValidator : AbstractValidator<ExternalLoginRequest>
{
    public ExternalLoginRequestValidator()
    {
        RuleFor(x => x.Provider)
            .IsInEnum().WithMessage("Invalid external authentication provider.");

        RuleFor(x => x.Token)
            .NotEmpty().WithMessage("External authentication token is required.");
    }
}
