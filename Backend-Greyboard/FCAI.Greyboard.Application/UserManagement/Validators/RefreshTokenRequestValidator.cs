using FluentValidation;
using Greyboard.Application.Abstractions.UserManagement.DTOs;

namespace Greyboard.Application.UserManagement.Validators;

public class RefreshTokenRequestValidator : AbstractValidator<RefreshTokenRequest>
{
    public RefreshTokenRequestValidator()
    {
        RuleFor(x => x.RefreshToken)
            .NotEmpty().WithMessage("Refresh token is required.");
    }
}
