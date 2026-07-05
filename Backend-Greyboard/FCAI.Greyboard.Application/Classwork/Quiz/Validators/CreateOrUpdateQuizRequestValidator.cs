using FCAI.Greyboard.Domain.Entities.Classwork.Quiz.Enums;
using FluentValidation;
using Greyboard.Application.Abstractions.CourseManagement.DTOs;

namespace Greyboard.Application.CourseManagement.Validators;

public class CreateOrUpdateQuizRequestValidator : AbstractValidator<CreateOrUpdateQuizRequest>
{
    public CreateOrUpdateQuizRequestValidator()
    {
        RuleFor(x => x.Title)
            .NotEmpty().WithMessage("Quiz title is required.")
            .MaximumLength(256).WithMessage("Quiz title must not exceed 256 characters.");

        RuleFor(x => x.Description)
            .MaximumLength(2000).WithMessage("Description must not exceed 2000 characters.")
            .When(x => x.Description is not null);

        RuleFor(x => x.StartDateTime)
            .NotEmpty().WithMessage("Start date time is required.")
            .GreaterThan(DateTime.MinValue).WithMessage("Start date time must be a valid date.");

        RuleFor(x => x.DurationMinutes)
            .GreaterThan(0).WithMessage("Duration must be greater than 0 minutes.");

        RuleFor(x => x.TotalPoints)
            .GreaterThan(0).WithMessage("Total points must be greater than 0.");

        RuleFor(x => x.QuizType)
            .IsInEnum().WithMessage("Invalid quiz type value.");

        RuleFor(x => x.Questions)
            .NotEmpty().WithMessage("At least one question is required.");

        RuleFor(x => x)
            .Must(x => x.Questions.Sum(q => q.Points) == x.TotalPoints)
            .WithMessage("The sum of question points must equal the total points.")
            .When(x => x.Questions.Count > 0);

        RuleForEach(x => x.Questions).SetValidator(new QuizQuestionDtoValidator());
    }
}

public class QuizQuestionDtoValidator : AbstractValidator<QuizQuestionDto>
{
    public QuizQuestionDtoValidator()
    {
        RuleFor(x => x.QuestionText)
            .NotEmpty().WithMessage("Question text is required.");

        RuleFor(x => x.Points)
            .GreaterThan(0).WithMessage("Question points must be greater than 0.");

        RuleFor(x => x.QuestionType)
            .IsInEnum().WithMessage("Invalid question type value.");

        RuleFor(x => x.OrderIndex)
            .GreaterThanOrEqualTo(0).WithMessage("Order index must be zero or greater.");

        RuleFor(x => x.Options)
            .NotEmpty().WithMessage("MCQ questions must have at least one option.")
            .When(x => x.QuestionType == QuestionType.MCQ);

        RuleFor(x => x.CorrectOptionIndex)
            .NotNull().WithMessage("MCQ questions must have a correct option index.")
            .When(x => x.QuestionType == QuestionType.MCQ);

        RuleForEach(x => x.Options).SetValidator(new QuizQuestionOptionDtoValidator());
    }
}

public class QuizQuestionOptionDtoValidator : AbstractValidator<QuizQuestionOptionDto>
{
    public QuizQuestionOptionDtoValidator()
    {
        RuleFor(x => x.OptionText)
            .NotEmpty().WithMessage("Option text is required.");

        RuleFor(x => x.OrderIndex)
            .GreaterThanOrEqualTo(0).WithMessage("Option order index must be zero or greater.");
    }
}
