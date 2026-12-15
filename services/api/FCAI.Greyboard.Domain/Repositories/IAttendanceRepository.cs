using FCAI.Greyboard.Domain.Entities.Classwork.Attendance;

namespace FCAI.Greyboard.Domain.Repositories;

public record AttendanceScanProjection(
    Guid ScanId,
    Guid StudentUserId,
    string? StudentIdInCourse,
    string StudentFullName);

public record AttendanceWithScansProjection(
    Guid AttendanceId,
    string TopicName,
    int TotalNumberOfAttendedStudents,
    decimal TotalPoints,
    bool IsPublished,
    List<AttendanceScanProjection> Scans);

public interface IAttendanceRepository
{
    Task<List<AttendanceWithScansProjection>> GetAllAttendancesWithScansAsync(Guid courseId, CancellationToken cancellationToken = default);
    Task<List<AttendanceScanProjection>> GetScansByAttendanceIdAsync(Guid attendanceId, CancellationToken cancellationToken = default);
    Task<QRCodeScan?> GetStudentScanForAttendanceAsync(Guid attendanceId, Guid studentUserId, CancellationToken cancellationToken = default);
    Task<QRCode?> GetQRCodeByCodeAsync(string code, CancellationToken cancellationToken = default);
    Task<QRCode?> GetMostRecentQRCodeForAttendanceAsync(Guid attendanceId, CancellationToken cancellationToken = default);
}
