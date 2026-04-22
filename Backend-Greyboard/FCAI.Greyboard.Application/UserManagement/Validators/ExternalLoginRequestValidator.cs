using FCAI.Greyboard.Application.Abstraction.UserManagement.DTOs;
using FCAI.Greyboard.Application.Abstraction.UserManagement.Enums;
using FluentValidation;
using Greyboard.Application.SharedKernel;

namespace Greyboard.Application.UserManagement.Validators;

public class ExternalLoginRequestValidator : AbstractValidator<ExternalLoginRequest>
{
    public ExternalLoginRequestValidator()
    {
        RuleFor(x => x.Provider)
            .IsInEnum().WithMessage("Invalid external authentication provider.");

        RuleFor(x => x.Token)
            .NotEmpty().WithMessage("External authentication token is required.");

        RuleFor(x => x.Username)
            .NotEmpty().WithMessage("Username is required.")
            .MinimumLength(3).WithMessage("Username must be at least 3 characters.")
            .MaximumLength(50).WithMessage("Username must not exceed 50 characters.")
            .Matches(@"^[a-zA-Z0-9_]+$").WithMessage("Username can only contain letters, numbers, and underscores.");

        RuleFor(x => x.DateOfBirth)
            .NotEmpty().WithMessage("Date of birth is required.")
            .Must(BeInThePast).WithMessage("Date of birth must be in the past.")
            .Must(BeAPlausibleAge).WithMessage("Date of birth must be after the year 1900.");

        RuleFor(x => x.Country)
            .NotEmpty().WithMessage("Country is required.")
            .Must(BeAValidCountry).WithMessage("The specified country is not recognized.");

        RuleFor(x => x.Password)
            .NotEmpty().WithMessage("Password is required.")
            .MinimumLength(8).WithMessage("Password must be at least 8 characters.")
            .Matches(@"[A-Z]").WithMessage("Password must contain at least one uppercase letter.")
            .Matches(@"[0-9]").WithMessage("Password must contain at least one number.")
            .Matches(@"[^a-zA-Z0-9]").WithMessage("Password must contain at least one special character.");

        RuleFor(x => x.ConfirmPassword)
            .NotEmpty().WithMessage("Confirm password is required.")
            .Equal(x => x.Password).WithMessage("Confirm password must match the password.");
    }

    private static bool BeInThePast(DateOnly dateOfBirth)
    {
        return dateOfBirth < DateOnly.FromDateTime(DateTime.UtcNow);
    }

    private static bool BeAPlausibleAge(DateOnly dateOfBirth)
    {
        return dateOfBirth.Year >= 1900;
    }

    private static bool BeAValidCountry(string country)
    {
        return CountryList.ValidCountries.Contains(country);
    }
}
