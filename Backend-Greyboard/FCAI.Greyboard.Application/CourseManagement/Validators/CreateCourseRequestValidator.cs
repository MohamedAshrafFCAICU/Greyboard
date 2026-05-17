using FluentValidation;
using Greyboard.Application.Abstractions.CourseManagement.DTOs;

namespace Greyboard.Application.CourseManagement.Validators;

public class CreateCourseRequestValidator : AbstractValidator<CreateOrUpdateCourseRequest>
{
    public CreateCourseRequestValidator()
    {
        RuleFor(x => x.CourseName)
            .NotEmpty().WithMessage("Course name is required.")
            .MaximumLength(256).WithMessage("Course name must not exceed 256 characters.");

        RuleFor(x => x.CourseCode)
            .MaximumLength(50).WithMessage("Course code must not exceed 50 characters.")
            .When(x => x.CourseCode is not null);

        RuleFor(x => x.Description)
            .MaximumLength(2000).WithMessage("Description must not exceed 2000 characters.")
            .When(x => x.Description is not null);

        RuleFor(x => x.CoverImageUrl)
            .MaximumLength(500).WithMessage("Cover image URL must not exceed 500 characters.")
            .When(x => x.CoverImageUrl is not null);

        RuleFor(x => x.Visibility)
            .IsInEnum().WithMessage("Invalid course visibility value.");

        RuleFor(x => x.MaxStudents)
            .GreaterThan(0).WithMessage("Maximum students must be greater than 0.")
            .When(x => x.MaxStudents.HasValue);

        RuleFor(x => x.SpecifiedDomain)
            .MaximumLength(256).WithMessage("Specified domain must not exceed 256 characters.")
            .When(x => x.SpecifiedDomain is not null);

        RuleFor(x => x.IdGenType)
            .IsInEnum().WithMessage("Invalid student ID generation type.");
    }
}
