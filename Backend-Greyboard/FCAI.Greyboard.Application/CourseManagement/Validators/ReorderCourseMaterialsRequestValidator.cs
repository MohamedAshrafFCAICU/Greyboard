using FluentValidation;
using Greyboard.Application.Abstractions.CourseManagement.DTOs;

namespace Greyboard.Application.CourseManagement.Validators;

public class ReorderCourseMaterialsRequestValidator : AbstractValidator<ReorderCourseMaterialsRequest>
{
    public ReorderCourseMaterialsRequestValidator()
    {
        RuleFor(x => x.MaterialIds)
            .NotEmpty().WithMessage("Material IDs list is required.")
            .Must(ids => ids.Count == ids.Distinct().Count())
            .WithMessage("Duplicate material IDs are not allowed.");
    }
}
