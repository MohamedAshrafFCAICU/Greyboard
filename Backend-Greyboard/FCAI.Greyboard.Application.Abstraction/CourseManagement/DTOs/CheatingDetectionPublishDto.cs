namespace Greyboard.Application.Abstractions.CourseManagement.DTOs;

public class CheatingDetectionPublishDto
{
    public Guid QuizSubmissionId { get; set; }
    public Guid QuizId { get; set; }
    public Guid StudentUserId { get; set; }
    public string UserFullName { get; set; } = string.Empty;
    public string? StudentIdInCourse { get; set; }
    public string VideoPath { get; set; } = string.Empty;
    public long VideoSize { get; set; }
    public TimeSpan VideoDuration { get; set; }
    public DateTime SubmittedAt { get; set; }
}
