using FluentValidation;
using Greyboard.Application.Abstractions.Calendar.DTOs;

namespace Greyboard.Application.Calendar.Validators;

public class CreateCourseCalendarEventRequestValidator : AbstractValidator<CreateCourseCalendarEventRequest>
{
    public CreateCourseCalendarEventRequestValidator()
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

        RuleFor(x => x.EventType)
            .IsInEnum().WithMessage("Invalid event type.");

        RuleFor(x => x.RecurrenceEndDate)
            .NotNull().WithMessage("Recurrence end date is required when event is recurring.")
            .GreaterThan(x => x.EndDateTime).WithMessage("Recurrence end date must be after the event end date/time.")
            .When(x => x.IsRecurring);
    }
}
