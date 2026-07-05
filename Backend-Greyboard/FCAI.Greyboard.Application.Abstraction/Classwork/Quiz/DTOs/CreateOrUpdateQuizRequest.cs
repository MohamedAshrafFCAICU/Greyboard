using FCAI.Greyboard.Domain.Entities.Classwork.Quiz.Enums;

namespace Greyboard.Application.Abstractions.CourseManagement.DTOs;

public class CreateOrUpdateQuizRequest
{
    public Guid? QuizId { get; set; }
    public string Title { get; set; } = string.Empty;
    public string? Description { get; set; }
    public DateTime StartDateTime { get; set; }
    public int DurationMinutes { get; set; }
    public decimal TotalPoints { get; set; }
    public QuizType QuizType { get; set; }
    public bool RandomizeQuestions { get; set; }
    public bool ShowCorrectAnswers { get; set; }
    public bool EnableAutoGradingForWrittenQuestions { get; set; }
    public bool EnableCheatDetection { get; set; }
    public List<QuizQuestionDto> Questions { get; set; } = [];
}

public class QuizQuestionDto
{
    public int OrderIndex { get; set; }
    public QuestionType QuestionType { get; set; }
    public decimal Points { get; set; }
    public string QuestionText { get; set; } = string.Empty;
    public string? AttachmentPath { get; set; }
    public int? CorrectOptionIndex { get; set; }
    public string? CorrectAnswer { get; set; }
    public List<QuizQuestionOptionDto> Options { get; set; } = [];
}

public class QuizQuestionOptionDto
{
    public int OrderIndex { get; set; }
    public string OptionText { get; set; } = string.Empty;
    public bool IsCorrect { get; set; }
}
