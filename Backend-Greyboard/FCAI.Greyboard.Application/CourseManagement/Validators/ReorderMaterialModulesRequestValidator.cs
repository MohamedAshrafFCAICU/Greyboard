using FluentValidation;
using Greyboard.Application.Abstractions.CourseManagement.DTOs;

namespace Greyboard.Application.CourseManagement.Validators;

public class ReorderMaterialModulesRequestValidator : AbstractValidator<ReorderMaterialModulesRequest>
{
    public ReorderMaterialModulesRequestValidator()
    {
        RuleFor(x => x.ModuleIds)
            .NotEmpty().WithMessage("Module IDs list is required.")
            .Must(ids => ids.Count == ids.Distinct().Count())
            .WithMessage("Duplicate module IDs are not allowed.");
    }
}
