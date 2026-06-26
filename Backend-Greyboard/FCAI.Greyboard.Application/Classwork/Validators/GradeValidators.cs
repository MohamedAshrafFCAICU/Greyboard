using FluentValidation;
using Greyboard.Application.Abstractions.Classwork.DTOs;

namespace Greyboard.Application.Classwork.Validators;

public class AssignQuestionAnswerGradeRequestValidator : AbstractValidator<AssignQuestionAnswerGradeRequest>
{
    public AssignQuestionAnswerGradeRequestValidator()
    {
    }
}

public class AssignSubmissionGradeRequestValidator : AbstractValidator<AssignSubmissionGradeRequest>
{
    public AssignSubmissionGradeRequestValidator()
    {
    }
}

public class AssignGradeByStudentRequestValidator : AbstractValidator<AssignGradeByStudentRequest>
{
    public AssignGradeByStudentRequestValidator()
    {
    }
}

public class ReorderGradeItemsRequestValidator : AbstractValidator<ReorderGradeItemsRequest>
{
    public ReorderGradeItemsRequestValidator()
    {
        RuleFor(x => x.Items)
            .NotEmpty().WithMessage("Items list must not be empty.");

        RuleForEach(x => x.Items)
            .ChildRules(item =>
            {
                item.RuleFor(i => i.GradeItemId)
                    .NotEmpty().WithMessage("GradeItemId must not be empty.");
                item.RuleFor(i => i.OrderIndex)
                    .GreaterThanOrEqualTo(0).WithMessage("OrderIndex must be greater than or equal to 0.");
            });
    }
}

public class UpdateGradeItemTotalPointsRequestValidator : AbstractValidator<UpdateGradeItemTotalPointsRequest>
{
    public UpdateGradeItemTotalPointsRequestValidator()
    {
        RuleFor(x => x.TotalPoints)
            .GreaterThan(0).WithMessage("TotalPoints must be greater than 0.");
    }
}
