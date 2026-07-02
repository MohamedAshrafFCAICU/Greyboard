using FluentValidation;
using Greyboard.Application.Abstractions.CourseManagement.DTOs;

namespace Greyboard.Application.CourseManagement.Enrollment.Validators;

public class RespondToEnrollmentsBulkRequestValidator : AbstractValidator<RespondToEnrollmentsBulkRequest>
{
    public RespondToEnrollmentsBulkRequestValidator()
    {
        RuleFor(x => x.EnrollmentUserIds)
            .NotNull().WithMessage("Enrollment user IDs list is required.")
            .NotEmpty().WithMessage("At least one enrollment user ID must be provided.")
            .Must(ids => ids.Distinct().Count() == ids.Count)
            .WithMessage("Duplicate enrollment user IDs are not allowed.");

        RuleForEach(x => x.EnrollmentUserIds)
            .NotEmpty().WithMessage("Enrollment user ID must not be empty.");

        RuleFor(x => x.Response)
            .IsInEnum().WithMessage("Response must be either Accept (1) or Reject (0).");
    }
}
