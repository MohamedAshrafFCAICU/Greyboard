using Greyboard.Domain.Entities.Classwork;

namespace Greyboard.Domain.SharedKernel.Interfaces;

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
    List<AttendanceScanProjection> Scans);

public interface IAttendanceRepository
{
    Task<List<AttendanceWithScansProjection>> GetAllAttendancesWithScansAsync(Guid courseId, CancellationToken cancellationToken = default);
    Task<List<AttendanceScanProjection>> GetScansByAttendanceIdAsync(Guid attendanceId, CancellationToken cancellationToken = default);
    Task<QRCodeScan?> GetStudentScanForAttendanceAsync(Guid attendanceId, Guid studentUserId, CancellationToken cancellationToken = default);
    Task<QRCode?> GetQRCodeByCodeAsync(string code, CancellationToken cancellationToken = default);
    Task<QRCode?> GetMostRecentQRCodeForAttendanceAsync(Guid attendanceId, CancellationToken cancellationToken = default);
}
