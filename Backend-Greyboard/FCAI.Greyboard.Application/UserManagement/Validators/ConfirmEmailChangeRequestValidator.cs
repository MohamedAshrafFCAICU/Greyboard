using FluentValidation;
using Greyboard.Application.Abstractions.UserManagement.DTOs;

namespace Greyboard.Application.UserManagement.Validators;

public class ConfirmEmailChangeRequestValidator : AbstractValidator<ConfirmEmailChangeRequest>
{
    public ConfirmEmailChangeRequestValidator()
    {
        RuleFor(x => x.Code)
            .NotEmpty().WithMessage("Confirmation code is required.");
    }
}
