namespace Greyboard.Application.Abstractions.Classwork.DTOs;

public class AttendanceListResponse
{
    public Guid Id { get; set; }
    public string TopicName { get; set; } = string.Empty;
    public int TotalNumberOfAttendedStudents { get; set; }
    public decimal TotalPoints { get; set; }
    public bool IsPublished { get; set; }
    public List<AttendanceScanResponse> Scans { get; set; } = [];
}
