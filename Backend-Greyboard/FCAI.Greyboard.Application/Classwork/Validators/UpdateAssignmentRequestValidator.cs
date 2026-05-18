using FluentValidation;
using Greyboard.Application.Abstractions.Classwork.DTOs;

namespace Greyboard.Application.Classwork.Validators;

public class UpdateAssignmentRequestValidator : AbstractValidator<UpdateAssignmentRequest>
{
    public UpdateAssignmentRequestValidator()
    {
        RuleFor(x => x.Title)
            .NotEmpty().WithMessage("Title is required.")
            .MaximumLength(256).WithMessage("Title must not exceed 256 characters.");

        RuleFor(x => x.MaxPoints)
            .GreaterThan(0).WithMessage("Points must be greater than 0.");

        RuleFor(x => x.DueDate)
            .GreaterThan(DateTime.UtcNow).WithMessage("Due date must be in the future.");

        RuleFor(x => x.Instructions)
            .MaximumLength(5000).WithMessage("Instructions must not exceed 5000 characters.")
            .When(x => x.Instructions is not null);

        RuleFor(x => x.LatePenaltyDurationDays)
            .NotNull().WithMessage("Late penalty duration is required when late submission is allowed.")
            .GreaterThan(0).WithMessage("Late penalty duration must be greater than 0 days.")
            .When(x => x.AllowLateSubmission);

        RuleFor(x => x.LatePenaltyPercentagePerDay)
            .NotNull().WithMessage("Late penalty percentage is required when late submission is allowed.")
            .InclusiveBetween(0, 100).WithMessage("Late penalty percentage must be between 0 and 100.")
            .When(x => x.AllowLateSubmission);

        RuleFor(x => x.PlagiarismRiskThreshold)
            .NotNull().WithMessage("Plagiarism risk threshold is required when plagiarism detection is enabled.")
            .InclusiveBetween(0, 100).WithMessage("Plagiarism risk threshold must be between 0 and 100.")
            .When(x => x.CheckPlagiarism);

        RuleForEach(x => x.RemoveAttachmentIds)
            .NotEmpty().WithMessage("Attachment ID to remove cannot be empty.")
            .When(x => x.RemoveAttachmentIds is not null && x.RemoveAttachmentIds.Count > 0);
    }
}
