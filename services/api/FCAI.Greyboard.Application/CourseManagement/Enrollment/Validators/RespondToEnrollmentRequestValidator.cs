using FluentValidation;
using Greyboard.Application.Abstractions.CourseManagement.DTOs;

namespace Greyboard.Application.CourseManagement.Enrollment.Validators;

public class RespondToEnrollmentRequestValidator : AbstractValidator<RespondToEnrollmentRequest>
{
    public RespondToEnrollmentRequestValidator()
    {
        RuleFor(x => x.EnrollmentUserId)
            .NotEmpty().WithMessage("Enrollment user ID is required.");

        RuleFor(x => x.Response)
            .IsInEnum().WithMessage("Response must be either Accept (1) or Reject (0).");
    }
}
