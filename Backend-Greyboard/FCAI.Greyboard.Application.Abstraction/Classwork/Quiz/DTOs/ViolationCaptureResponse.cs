namespace Greyboard.Application.Abstractions.CourseManagement.DTOs;

public class ViolationCaptureResponse
{
    public string FileName { get; set; } = string.Empty;
    public string ViolationType { get; set; } = string.Empty;
    public long FileSizeBytes { get; set; }
    public string DownloadUrl { get; set; } = string.Empty;
}
