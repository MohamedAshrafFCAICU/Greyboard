using FluentValidation;
using Greyboard.Application.Abstractions.CourseManagement.DTOs;

namespace Greyboard.Application.CourseManagement.Enrollment.Validators;

public class ManageEnrollmentRequestValidator : AbstractValidator<ManageEnrollmentRequest>
{
    public ManageEnrollmentRequestValidator()
    {
        RuleFor(x => x.EnrollmentUserId)
            .NotEmpty().WithMessage("Enrollment user ID is required.");

        RuleFor(x => x.Action)
            .IsInEnum().WithMessage("Action must be either Remove (0) or AssignInstructor (1).");
    }
}
