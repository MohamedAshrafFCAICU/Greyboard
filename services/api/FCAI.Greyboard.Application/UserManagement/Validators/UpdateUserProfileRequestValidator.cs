using FluentValidation;
using Greyboard.Application.Abstractions.UserManagement.DTOs;
using Greyboard.Application.SharedKernel;

namespace Greyboard.Application.UserManagement.Validators;

public class UpdateUserProfileRequestValidator : AbstractValidator<UpdateUserProfileRequest>
{
    public UpdateUserProfileRequestValidator()
    {
        RuleFor(x => x.FirstName)
            .NotEmpty().WithMessage("First name is required.")
            .MaximumLength(100).WithMessage("First name must not exceed 100 characters.");

        RuleFor(x => x.LastName)
            .NotEmpty().WithMessage("Last name is required.")
            .MaximumLength(100).WithMessage("Last name must not exceed 100 characters.");

        RuleFor(x => x.Title)
            .MaximumLength(100).WithMessage("Title must not exceed 100 characters.")
            .When(x => !string.IsNullOrEmpty(x.Title));

        RuleFor(x => x.PhoneNumber)
            .Matches(@"^\+?[1-9]\d{6,14}$").WithMessage("Phone number must be a valid international format (e.g., +201234567890).")
            .When(x => !string.IsNullOrEmpty(x.PhoneNumber));

        RuleFor(x => x.DateOfBirth)
            .NotEmpty().WithMessage("Date of birth is required.")
            .Must(BeInThePast).WithMessage("Date of birth must be in the past.")
            .Must(BeAPlausibleAge).WithMessage("Date of birth must be after the year 1900.");

        RuleFor(x => x.Country)
            .NotEmpty().WithMessage("Country is required.")
            .Must(BeAValidCountry).WithMessage("The specified country is not recognized.");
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
