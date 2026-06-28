using Greyboard.Application.Abstractions.Classwork.DTOs;

namespace Greyboard.Application.Abstractions.Classwork.Services;

public interface IAttendanceService
{
    Task<GenerateQRCodeResponse> GenerateQRCodeAsync(Guid courseId, Guid userId, GenerateQRCodeRequest request, CancellationToken cancellationToken = default);
    Task ScanQRCodeAsync(Guid courseId, Guid userId, ScanQRCodeRequest request, CancellationToken cancellationToken = default);
    Task AddStudentAttendanceManuallyAsync(Guid courseId, Guid attendanceId, Guid userId, AddStudentAttendanceRequest request, CancellationToken cancellationToken = default);
    Task DeleteAttendanceAsync(Guid courseId, Guid attendanceId, Guid userId, CancellationToken cancellationToken = default);
    Task RemoveStudentScanAsync(Guid courseId, Guid attendanceId, Guid scanId, Guid userId, CancellationToken cancellationToken = default);
    Task<List<AttendanceListResponse>> GetAllAttendancesAsync(Guid courseId, Guid userId, CancellationToken cancellationToken = default);
    Task<List<AttendanceScanResponse>> GetScansByAttendanceIdAsync(Guid courseId, Guid attendanceId, Guid userId, CancellationToken cancellationToken = default);
}
