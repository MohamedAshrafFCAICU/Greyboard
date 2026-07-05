using FluentValidation;
using Greyboard.Application.Abstractions.CourseManagement.DTOs;

namespace Greyboard.Application.CourseManagement.Validators;

public class SubmitQuizRequestValidator : AbstractValidator<SubmitQuizRequest>
{
    public SubmitQuizRequestValidator()
    {
        RuleFor(x => x.Answers)
            .NotEmpty().WithMessage("Submission must contain at least one answer.");

        RuleForEach(x => x.Answers).SetValidator(new QuizAnswerDtoValidator());
    }
}

public class QuizAnswerDtoValidator : AbstractValidator<QuizAnswerDto>
{
    public QuizAnswerDtoValidator()
    {
        RuleFor(x => x.QuizQuestionId)
            .NotEmpty().WithMessage("Question ID is required.");

        RuleFor(x => x)
            .Must(x => x.ChosenOptionIndex.HasValue || !string.IsNullOrWhiteSpace(x.TextAnswer))
            .WithMessage("Either an option must be chosen or a text answer must be provided.");
    }
}
