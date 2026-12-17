using FluentValidation;
using Greyboard.Application.Abstractions.LiveSessions.DTOs;

namespace Greyboard.Application.LiveSessions.Validators;

public class CreateLiveSessionRequestValidator : AbstractValidator<CreateLiveSessionRequest>
{
    public CreateLiveSessionRequestValidator()
    {
        RuleFor(x => x.Title)
            .NotEmpty().WithMessage("Session title is required.")
            .MaximumLength(200).WithMessage("Session title cannot exceed 200 characters.");

        RuleFor(x => x.Description)
            .MaximumLength(1000).WithMessage("Description cannot exceed 1000 characters.");
    }
}
