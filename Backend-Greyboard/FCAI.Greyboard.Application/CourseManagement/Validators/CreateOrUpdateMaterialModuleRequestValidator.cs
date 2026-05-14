using FluentValidation;
using Greyboard.Application.Abstractions.CourseManagement.DTOs;

namespace Greyboard.Application.CourseManagement.Validators;

public class CreateOrUpdateMaterialModuleRequestValidator : AbstractValidator<CreateOrUpdateMaterialModuleRequest>
{
    public CreateOrUpdateMaterialModuleRequestValidator()
    {
        RuleFor(x => x.Name)
            .NotEmpty().WithMessage("Module name is required.")
            .MaximumLength(256).WithMessage("Module name must not exceed 256 characters.");

        RuleFor(x => x.Description)
            .MaximumLength(1000).WithMessage("Module description must not exceed 1000 characters.")
            .When(x => x.Description is not null);
    }
}
