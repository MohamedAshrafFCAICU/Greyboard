using FluentValidation;
using Greyboard.Application.Abstractions.CourseManagement.DTOs;

namespace Greyboard.Application.CourseManagement.Validators;

public class JoinCourseRequestValidator : AbstractValidator<JoinCourseRequest>
{
    public JoinCourseRequestValidator()
    {
        RuleFor(x => x)
            .Must(x => !string.IsNullOrWhiteSpace(x.GeneratedCode) || x.CourseId.HasValue)
            .WithMessage("Either a course code or a course ID must be provided.");

        RuleFor(x => x.GeneratedCode)
            .MaximumLength(8).WithMessage("Course code must not exceed 8 characters.")
            .When(x => !string.IsNullOrWhiteSpace(x.GeneratedCode));

        RuleFor(x => x.StudentIdInCourse)
            .MaximumLength(50).WithMessage("Student ID must not exceed 50 characters.")
            .When(x => !string.IsNullOrWhiteSpace(x.StudentIdInCourse));
    }
}
