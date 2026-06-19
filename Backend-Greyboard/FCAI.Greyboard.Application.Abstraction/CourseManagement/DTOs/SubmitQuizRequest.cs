namespace Greyboard.Application.Abstractions.CourseManagement.DTOs;

public class SubmitQuizRequest
{
    public List<QuizAnswerDto> Answers { get; set; } = [];
}

public class QuizAnswerDto
{
    public Guid QuizQuestionId { get; set; }
    public int? ChosenOptionIndex { get; set; }
    public string? TextAnswer { get; set; }
}
