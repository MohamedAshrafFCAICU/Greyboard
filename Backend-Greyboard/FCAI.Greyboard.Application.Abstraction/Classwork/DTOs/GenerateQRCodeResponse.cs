namespace Greyboard.Application.Abstractions.Classwork.DTOs;

public class GenerateQRCodeResponse
{
    public Guid QRCodeId { get; set; }
    public string GeneratedCode { get; set; } = string.Empty;
    public DateTime ExpiresAt { get; set; }
    public int DurationInMinutes { get; set; }
    public Guid AttendanceId { get; set; }
    public string TopicName { get; set; } = string.Empty;
}
