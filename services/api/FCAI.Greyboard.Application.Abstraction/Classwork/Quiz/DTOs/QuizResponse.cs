namespace Greyboard.Application.Abstractions.CourseManagement.DTOs;

public class QuizListItemResponse
{
    public Guid Id { get; set; }
    public string Title { get; set; } = string.Empty;
    public string? Description { get; set; }
    public DateTime StartDateTime { get; set; }
    public int DurationMinutes { get; set; }
    public decimal TotalPoints { get; set; }
    public int NumberOfQuestions { get; set; }
    public string QuizType { get; set; } = string.Empty;
    public bool EnableAutoGradingForWrittenQuestions { get; set; }
    public bool EnableCheatDetection { get; set; }
    public bool IsPublished { get; set; }
    public string Status { get; set; } = string.Empty;
    public string? DisplayStatus { get; set; }
    public string? SubmissionStatus { get; set; }
    public DateTime CreatedOn { get; set; }
}

public class QuizDetailResponse
{
    public Guid Id { get; set; }
    public string Title { get; set; } = string.Empty;
    public string? Description { get; set; }
    public DateTime StartDateTime { get; set; }
    public int DurationMinutes { get; set; }
    public decimal TotalPoints { get; set; }
    public int NumberOfQuestions { get; set; }
    public string QuizType { get; set; } = string.Empty;
    public bool RandomizeQuestions { get; set; }
    public bool ShowCorrectAnswers { get; set; }
    public bool EnableAutoGradingForWrittenQuestions { get; set; }
    public bool EnableCheatDetection { get; set; }
    public bool IsPublished { get; set; }
    public string Status { get; set; } = string.Empty;
    public DateTime CreatedOn { get; set; }
    public List<QuizQuestionResponse> Questions { get; set; } = [];
}

public class QuizQuestionResponse
{
    public Guid Id { get; set; }
    public int OrderIndex { get; set; }
    public string QuestionType { get; set; } = string.Empty;
    public decimal Points { get; set; }
    public string QuestionText { get; set; } = string.Empty;
    public string? AttachmentPath { get; set; }
    public int? CorrectOptionIndex { get; set; }
    public string? CorrectAnswer { get; set; }
    public List<QuizQuestionOptionResponse> Options { get; set; } = [];
}

public class QuizQuestionOptionResponse
{
    public Guid Id { get; set; }
    public int OrderIndex { get; set; }
    public string OptionText { get; set; } = string.Empty;
    public bool IsCorrect { get; set; }
}
