namespace Greyboard.Application.Abstractions.Classwork.DTOs;

public class GenerateQRCodeRequest
{
    public string TopicName { get; set; } = string.Empty;
    public int DurationInMinutes { get; set; }
    public int? ExpectedNumberOfStudents { get; set; }
    public decimal? Points { get; set; }
}
