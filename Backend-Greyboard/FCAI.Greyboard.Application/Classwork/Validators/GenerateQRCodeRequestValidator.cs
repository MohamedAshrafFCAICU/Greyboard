using FluentValidation;
using Greyboard.Application.Abstractions.Classwork.DTOs;

namespace Greyboard.Application.Classwork.Validators;

public class GenerateQRCodeRequestValidator : AbstractValidator<GenerateQRCodeRequest>
{
    public GenerateQRCodeRequestValidator()
    {
        RuleFor(x => x.TopicName)
            .NotEmpty().WithMessage("Topic name is required.")
            .MaximumLength(256).WithMessage("Topic name must not exceed 256 characters.");

        RuleFor(x => x.DurationInMinutes)
            .GreaterThan(0).WithMessage("Duration must be greater than 0 minutes.");

        RuleFor(x => x.ExpectedNumberOfStudents)
            .GreaterThan(0).WithMessage("Expected number of students must be greater than 0.")
            .When(x => x.ExpectedNumberOfStudents.HasValue);

        RuleFor(x => x.Points)
            .GreaterThan(0).WithMessage("Points must be greater than 0.")
            .When(x => x.Points.HasValue);
    }
}
