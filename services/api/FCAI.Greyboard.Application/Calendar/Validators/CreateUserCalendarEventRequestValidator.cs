using System.Text.RegularExpressions;
using FluentValidation;
using Greyboard.Application.Abstractions.Calendar.DTOs;

namespace Greyboard.Application.Calendar.Validators;

public class CreateUserCalendarEventRequestValidator : AbstractValidator<CreateUserCalendarEventRequest>
{
    private static readonly Regex HexColorRegex = new(@"^#([0-9A-Fa-f]{6}|[0-9A-Fa-f]{3})$", RegexOptions.Compiled);

    public CreateUserCalendarEventRequestValidator()
    {
        RuleFor(x => x.Title)
            .NotEmpty().WithMessage("Title is required.")
            .MaximumLength(256).WithMessage("Title must not exceed 256 characters.");

        RuleFor(x => x.Description)
            .MaximumLength(2000).WithMessage("Description must not exceed 2000 characters.")
            .When(x => x.Description is not null);

        RuleFor(x => x.StartDateTime)
            .NotEmpty().WithMessage("Start date/time is required.");

        RuleFor(x => x.EndDateTime)
            .NotEmpty().WithMessage("End date/time is required.")
            .GreaterThan(x => x.StartDateTime).WithMessage("End date/time must be after start date/time.");

        RuleFor(x => x.Color)
            .Must(color => HexColorRegex.IsMatch(color!))
            .WithMessage("Color must be a valid hex color code (e.g., #FF5733).")
            .When(x => x.Color is not null);

        RuleFor(x => x.RecurrenceEndDate)
            .NotNull().WithMessage("Recurrence end date is required when event is recurring.")
            .GreaterThan(x => x.EndDateTime).WithMessage("Recurrence end date must be after the event end date/time.")
            .When(x => x.IsRecurring);
    }
}
