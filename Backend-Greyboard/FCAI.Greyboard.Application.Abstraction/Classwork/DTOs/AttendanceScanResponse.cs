namespace Greyboard.Application.Abstractions.Classwork.DTOs;

public class AttendanceScanResponse
{
    public Guid ScanId { get; set; }
    public Guid StudentUserId { get; set; }
    public string? StudentIdInCourse { get; set; }
    public string StudentFullName { get; set; } = string.Empty;
}
