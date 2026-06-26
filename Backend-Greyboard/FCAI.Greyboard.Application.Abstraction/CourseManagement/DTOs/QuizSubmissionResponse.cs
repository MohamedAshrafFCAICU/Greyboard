namespace Greyboard.Application.Abstractions.CourseManagement.DTOs;

public class QuizSubmissionListResponse
{
    public List<QuizSubmissionItemResponse> Submissions { get; set; } = [];
    public int TotalCount { get; set; }
}

public class QuizSubmissionItemResponse
{
    public Guid SubmissionId { get; set; }
    public string StudentFullName { get; set; } = string.Empty;
    public string? StudentIdInCourse { get; set; }
    public DateTime SubmissionDateTime { get; set; }
    public string GradingStatus { get; set; } = string.Empty;
}

public class QuizSubmissionDetailResponse
{
    public Guid SubmissionId { get; set; }
    public string StudentFullName { get; set; } = string.Empty;
    public string? StudentIdInCourse { get; set; }
    public DateTime SubmissionDateTime { get; set; }
    public decimal? TotalScore { get; set; }
    public decimal QuizTotalPoints { get; set; }
    public string GradingStatus { get; set; } = string.Empty;
    public List<SubmissionQuestionDetailResponse> Questions { get; set; } = [];
}

public class SubmissionQuestionDetailResponse
{
    public Guid QuestionId { get; set; }
    public int OrderIndex { get; set; }
    public string QuestionType { get; set; } = string.Empty;
    public decimal Points { get; set; }
    public string QuestionText { get; set; } = string.Empty;
    public string? AttachmentPath { get; set; }
    public int? CorrectOptionIndex { get; set; }
    public string? CorrectAnswer { get; set; }
    public List<SubmissionOptionDetailResponse> Options { get; set; } = [];
    public SubmissionAnswerDetailResponse? StudentAnswer { get; set; }
    public decimal? Score { get; set; }
}

public class SubmissionOptionDetailResponse
{
    public Guid OptionId { get; set; }
    public int OrderIndex { get; set; }
    public string OptionText { get; set; } = string.Empty;
    public bool IsCorrect { get; set; }
}

public class SubmissionAnswerDetailResponse
{
    public Guid AnswerId { get; set; }
    public int? ChosenOptionIndex { get; set; }
    public string? TextAnswer { get; set; }
    public bool? IsCorrect { get; set; }
    public decimal? Score { get; set; }
}
