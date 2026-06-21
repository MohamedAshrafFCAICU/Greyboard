using System.Security.Cryptography;
using Greyboard.Application.Abstractions.Classwork.DTOs;
using Greyboard.Application.Abstractions.Classwork.Services;
using Greyboard.Application.CourseManagement.Helpers;
using Greyboard.Application.SharedKernel.Exceptions;
using Greyboard.Domain.Entities.Classwork;
using Greyboard.Domain.Entities.Classwork.Enums;
using Greyboard.Domain.Entities.CourseManagement.Enums;
using Greyboard.Domain.SharedKernel.Interfaces;
using Microsoft.Extensions.Logging;

namespace Greyboard.Application.Classwork.Services;

public class AttendanceService : IAttendanceService
{
    private readonly IUnitOfWork _unitOfWork;
    private readonly ICourseEnrollmentRepository _enrollmentRepository;
    private readonly IAttendanceRepository _attendanceRepository;
    private readonly ILogger<AttendanceService> _logger;

    public AttendanceService(
        IUnitOfWork unitOfWork,
        ICourseEnrollmentRepository enrollmentRepository,
        IAttendanceRepository attendanceRepository,
        ILogger<AttendanceService> logger)
    {
        _unitOfWork = unitOfWork;
        _enrollmentRepository = enrollmentRepository;
        _attendanceRepository = attendanceRepository;
        _logger = logger;
    }

    public async Task<GenerateQRCodeResponse> GenerateQRCodeAsync(
        Guid courseId, Guid userId, GenerateQRCodeRequest request, CancellationToken cancellationToken = default)
    {
        return await _unitOfWork.ExecuteInTransactionAsync(async ct =>
        {
            var course = await CourseHelper.GetCourseOrThrowAsync(_unitOfWork, courseId, ct);
            var enrollment = await CourseHelper.GetEnrollmentIfNotCreatorAsync(_enrollmentRepository, course, userId, ct);
            CourseHelper.EnsureInstructorAccess(course, userId, enrollment);

            var attendance = await FindOrCreateAttendanceAsync(courseId, request, ct);

            var code = GenerateSecureCode();
            var qrCode = QRCode.Create(
                attendance.Id,
                userId,
                code,
                request.DurationInMinutes,
                request.ExpectedNumberOfStudents);

            await _unitOfWork.Repository<QRCode, Guid>().AddAsync(qrCode, ct);
            await _unitOfWork.SaveChangesAsync(ct);

            return new GenerateQRCodeResponse
            {
                QRCodeId = qrCode.Id,
                GeneratedCode = qrCode.GeneratedCode,
                ExpiresAt = qrCode.ExpiresAt,
                DurationInMinutes = qrCode.DurationBeforeExpiration,
                AttendanceId = attendance.Id,
                TopicName = attendance.TopicName
            };
        }, cancellationToken);
    }

    public async Task ScanQRCodeAsync(
        Guid courseId, Guid userId, ScanQRCodeRequest request, CancellationToken cancellationToken = default)
    {
        await _unitOfWork.ExecuteInTransactionAsync(async ct =>
        {
            var course = await CourseHelper.GetCourseOrThrowAsync(_unitOfWork, courseId, ct);
            var enrollment = await CourseHelper.GetEnrollmentIfNotCreatorAsync(_enrollmentRepository, course, userId, ct);
            EnsureStudentAccess(course, userId, enrollment);

            var qrCode = await _attendanceRepository.GetQRCodeByCodeAsync(request.Code, ct);
            ValidateQRCodeForScan(qrCode, courseId);

            var existingScan = await _attendanceRepository.GetStudentScanForAttendanceAsync(qrCode!.AttendanceId, userId, ct);
            
            // If scan exists and is deleted, restore it
            if (existingScan is not null)
            {
                if (existingScan.IsDeleted)
                {
                    var scanForUpdate = await _unitOfWork.Repository<QRCodeScan, Guid>().GetByIdForUpdateAsync(existingScan.Id, ct);
                    scanForUpdate!.Restore();

                    var qrCodeForUpdate = await _unitOfWork.Repository<QRCode, Guid>().GetByIdForUpdateAsync(qrCode.Id, ct);
                    qrCodeForUpdate!.IncrementScannedCount();

                    await RestoreGradeForStudentAsync(qrCode.AttendanceId, userId, ct);
                    await IncrementAttendanceCountAsync(qrCode.AttendanceId, ct);
                }
                else
                {
                    throw new BusinessRuleException("AlreadyScanned", "You have already recorded attendance for this topic.");
                }
            }
            else
            {
                // Create new scan
                var qrCodeForUpdate = await _unitOfWork.Repository<QRCode, Guid>().GetByIdForUpdateAsync(qrCode.Id, ct);
                qrCodeForUpdate!.IncrementScannedCount();

                var scan = QRCodeScan.Create(qrCode.Id, userId);
                await _unitOfWork.Repository<QRCodeScan, Guid>().AddAsync(scan, ct);

                await CreateGradeForStudentAsync(qrCode.AttendanceId, userId, ct);
                await IncrementAttendanceCountAsync(qrCode.AttendanceId, ct);
            }

            await _unitOfWork.SaveChangesAsync(ct);
        }, cancellationToken);
    }

    public async Task AddStudentAttendanceManuallyAsync(
        Guid courseId, Guid attendanceId, Guid userId, AddStudentAttendanceRequest request, CancellationToken cancellationToken = default)
    {
        await _unitOfWork.ExecuteInTransactionAsync(async ct =>
        {
            var course = await CourseHelper.GetCourseOrThrowAsync(_unitOfWork, courseId, ct);
            var enrollment = await CourseHelper.GetEnrollmentIfNotCreatorAsync(_enrollmentRepository, course, userId, ct);
            CourseHelper.EnsureInstructorAccess(course, userId, enrollment);

            var attendance = await GetAttendanceOrThrowAsync(attendanceId, courseId, ct);

            var studentEnrollment = await ResolveStudentByIdInCourseAsync(courseId, request.StudentIdInCourse, ct);

            var existingScan = await _attendanceRepository.GetStudentScanForAttendanceAsync(attendanceId, studentEnrollment.UserId, ct);
            
            // If scan exists and is deleted, restore it
            if (existingScan is not null)
            {
                if (existingScan.IsDeleted)
                {
                    var scanForUpdate = await _unitOfWork.Repository<QRCodeScan, Guid>().GetByIdForUpdateAsync(existingScan.Id, ct);
                    scanForUpdate!.Restore();

                    // Increment the QR code scanned count
                    var qrCodeForUpdate = await _unitOfWork.Repository<QRCode, Guid>().GetByIdForUpdateAsync(existingScan.QRCodeId, ct);
                    qrCodeForUpdate!.IncrementScannedCount();

                    await RestoreGradeForStudentAsync(attendanceId, studentEnrollment.UserId, ct);
                    await IncrementAttendanceCountAsync(attendanceId, ct);
                }
                else
                {
                    throw new BusinessRuleException("AlreadyAttended", "This student has already been recorded for this attendance topic.");
                }
            }
            else
            {
                var mostRecentQRCode = await _attendanceRepository.GetMostRecentQRCodeForAttendanceAsync(attendanceId, ct);
                if (mostRecentQRCode is null)
                    throw new BusinessRuleException("NoQRCode", "No QR code exists for this attendance topic. Generate a QR code first.");

                var scan = QRCodeScan.Create(mostRecentQRCode.Id, studentEnrollment.UserId);
                await _unitOfWork.Repository<QRCodeScan, Guid>().AddAsync(scan, ct);

                await CreateGradeForStudentAsync(attendanceId, studentEnrollment.UserId, ct);
                await IncrementAttendanceCountAsync(attendanceId, ct);
            }

            await _unitOfWork.SaveChangesAsync(ct);
        }, cancellationToken);
    }

    public async Task DeleteAttendanceAsync(
        Guid courseId, Guid attendanceId, Guid userId, CancellationToken cancellationToken = default)
    {
        await _unitOfWork.ExecuteInTransactionAsync(async ct =>
        {
            var course = await CourseHelper.GetCourseOrThrowAsync(_unitOfWork, courseId, ct);
            var enrollment = await CourseHelper.GetEnrollmentIfNotCreatorAsync(_enrollmentRepository, course, userId, ct);
            CourseHelper.EnsureInstructorAccess(course, userId, enrollment);

            var attendance = await _unitOfWork.Repository<Attendance, Guid>().GetByIdForUpdateAsync(attendanceId, ct);
            if (attendance is null || attendance.CourseId != courseId)
                throw NotFoundException.ForEntity<Attendance>(attendanceId);
            if (attendance.IsDeleted)
                throw new BusinessRuleException("AttendanceDeleted", "This attendance topic has already been deleted.");

            attendance.MarkAsDeleted(userId.ToString());

            await SoftDeleteQRCodesAndScansAsync(attendanceId, userId.ToString(), ct);
            await SoftDeleteGradeItemAndGradesAsync(attendanceId, userId.ToString(), ct);

            await _unitOfWork.SaveChangesAsync(ct);
        }, cancellationToken);
    }

    public async Task RemoveStudentScanAsync(
        Guid courseId, Guid attendanceId, Guid scanId, Guid userId, CancellationToken cancellationToken = default)
    {
        var course = await CourseHelper.GetCourseOrThrowAsync(_unitOfWork, courseId, cancellationToken);
        var enrollment = await CourseHelper.GetEnrollmentIfNotCreatorAsync(_enrollmentRepository, course, userId, cancellationToken);
        CourseHelper.EnsureInstructorAccess(course, userId, enrollment);

        await GetAttendanceOrThrowAsync(attendanceId, courseId, cancellationToken);

        var scan = await _unitOfWork.Repository<QRCodeScan, Guid>()
            .GetByIdForUpdateAsync(scanId, cancellationToken);
        if (scan is null || scan.IsDeleted)
            throw NotFoundException.ForEntity<QRCodeScan>(scanId);

        var qrCode = await _unitOfWork.Repository<QRCode, Guid>()
            .GetByIdForUpdateAsync(scan.QRCodeId, cancellationToken);
        if (qrCode is null || qrCode.AttendanceId != attendanceId)
            throw new BusinessRuleException("ScanNotRelated", "This scan does not belong to the specified attendance topic.");

        scan.MarkAsDeleted(userId.ToString());

        qrCode.DecrementScannedCount();

        await DecrementAttendanceCountAsync(attendanceId, cancellationToken);

        var grade = await _unitOfWork.Repository<Grade, Guid>()
            .GetFirstOrDefaultAsync(g => g.StudentUserId == scan.StudentUserId && !g.IsDeleted, cancellationToken);
        if (grade is not null)
        {
            var gradeItem = await _unitOfWork.Repository<GradeItem, Guid>()
                .GetFirstOrDefaultAsync(gi => gi.AttendanceId == attendanceId && !gi.IsDeleted, cancellationToken);
            if (gradeItem is not null)
            {
                var studentGrade = await _unitOfWork.Repository<Grade, Guid>()
                    .GetFirstOrDefaultAsync(g => g.GradeItemId == gradeItem.Id && g.StudentUserId == scan.StudentUserId && !g.IsDeleted, cancellationToken);
                if (studentGrade is not null)
                {
                    var gradeForUpdate = await _unitOfWork.Repository<Grade, Guid>()
                        .GetByIdForUpdateAsync(studentGrade.Id, cancellationToken);
                    gradeForUpdate?.MarkAsDeleted(userId.ToString());
                }
            }
        }

        await _unitOfWork.SaveChangesAsync(cancellationToken);
    }

    public async Task<List<AttendanceListResponse>> GetAllAttendancesAsync(
        Guid courseId, Guid userId, CancellationToken cancellationToken = default)
    {
        var course = await CourseHelper.GetCourseOrThrowAsync(_unitOfWork, courseId, cancellationToken);
        var enrollment = await CourseHelper.GetEnrollmentIfNotCreatorAsync(_enrollmentRepository, course, userId, cancellationToken);
        CourseHelper.EnsureInstructorAccess(course, userId, enrollment);

        var projections = await _attendanceRepository.GetAllAttendancesWithScansAsync(courseId, cancellationToken);

        return projections.Select(p => new AttendanceListResponse
        {
            Id = p.AttendanceId,
            TopicName = p.TopicName,
            TotalNumberOfAttendedStudents = p.TotalNumberOfAttendedStudents,
            TotalPoints = p.TotalPoints,
            Scans = p.Scans.Select(s => new AttendanceScanResponse
            {
                ScanId = s.ScanId,
                StudentUserId = s.StudentUserId,
                StudentIdInCourse = s.StudentIdInCourse,
                StudentFullName = s.StudentFullName
            }).ToList()
        }).ToList();
    }

    public async Task<List<AttendanceScanResponse>> GetScansByAttendanceIdAsync(
        Guid courseId, Guid attendanceId, Guid userId, CancellationToken cancellationToken = default)
    {
        var course = await CourseHelper.GetCourseOrThrowAsync(_unitOfWork, courseId, cancellationToken);
        var enrollment = await CourseHelper.GetEnrollmentIfNotCreatorAsync(_enrollmentRepository, course, userId, cancellationToken);
        CourseHelper.EnsureInstructorAccess(course, userId, enrollment);

        await GetAttendanceOrThrowAsync(attendanceId, courseId, cancellationToken);

        var scans = await _attendanceRepository.GetScansByAttendanceIdAsync(attendanceId, cancellationToken);

        return scans.Select(s => new AttendanceScanResponse
        {
            ScanId = s.ScanId,
            StudentUserId = s.StudentUserId,
            StudentIdInCourse = s.StudentIdInCourse,
            StudentFullName = s.StudentFullName
        }).ToList();
    }

    #region Private Helpers

    private async Task<Attendance> FindOrCreateAttendanceAsync(
        Guid courseId, GenerateQRCodeRequest request, CancellationToken ct)
    {
        var existing = await _unitOfWork.Repository<Attendance, Guid>()
            .GetFirstOrDefaultAsync(a => a.CourseId == courseId && a.TopicName == request.TopicName && !a.IsDeleted, ct);

        if (existing is not null)
            return existing;

        if (!request.Points.HasValue || request.Points <= 0)
            throw new BusinessRuleException("PointsRequired", "Points are required when creating a new attendance topic.");

        var attendance = Attendance.Create(courseId, request.TopicName, request.Points.Value);
        await _unitOfWork.Repository<Attendance, Guid>().AddAsync(attendance, ct);

        var gradeItem = GradeItem.Create(
            courseId,
            request.TopicName,
            request.Points.Value,
            GradeItemType.Attendance,
            false,
            attendanceId: attendance.Id);
        await _unitOfWork.Repository<GradeItem, Guid>().AddAsync(gradeItem, ct);

        return attendance;
    }

    private static void ValidateQRCodeForScan(QRCode? qrCode, Guid courseId)
    {
        if (qrCode is null || qrCode.IsDeleted)
            throw new BusinessRuleException("InvalidQRCode", "This QR code is invalid or does not exist.");

        if (qrCode.IsExpired)
            throw new BusinessRuleException("QRCodeExpired", "This QR code has expired.");

        if (!qrCode.HasCapacity)
            throw new BusinessRuleException("QRCodeCapacityReached", "This QR code has reached the maximum number of scans.");
    }

    private async Task CreateGradeForStudentAsync(Guid attendanceId, Guid studentUserId, CancellationToken ct)
    {
        var gradeItem = await _unitOfWork.Repository<GradeItem, Guid>()
            .GetFirstOrDefaultAsync(gi => gi.AttendanceId == attendanceId && !gi.IsDeleted, ct);

        if (gradeItem is null)
            return;

        var existingGrade = await _unitOfWork.Repository<Grade, Guid>()
            .GetFirstOrDefaultAsync(g => g.GradeItemId == gradeItem.Id && g.StudentUserId == studentUserId && !g.IsDeleted, ct);

        if (existingGrade is not null)
            return;

        var grade = Grade.Create(gradeItem.Id, studentUserId, gradeItem.TotalPoints);
        await _unitOfWork.Repository<Grade, Guid>().AddAsync(grade, ct);
    }

    private async Task RestoreGradeForStudentAsync(Guid attendanceId, Guid studentUserId, CancellationToken ct)
    {
        var gradeItem = await _unitOfWork.Repository<GradeItem, Guid>()
            .GetFirstOrDefaultAsync(gi => gi.AttendanceId == attendanceId && !gi.IsDeleted, ct);

        if (gradeItem is null)
            return;

        // First check if any grade exists (deleted or not) - unique constraint on (GradeItemId, StudentUserId)
        var existingGradeId = await _unitOfWork.Repository<Grade, Guid>()
            .GetAsync(g => g.GradeItemId == gradeItem.Id && g.StudentUserId == studentUserId, ct);
        
        var existingGrade = existingGradeId.FirstOrDefault();

        if (existingGrade is not null)
        {
            if (existingGrade.IsDeleted)
            {
                // Restore the deleted grade - load it for update with tracking
                var gradeForUpdate = await _unitOfWork.Repository<Grade, Guid>().GetByIdForUpdateAsync(existingGrade.Id, ct);
                gradeForUpdate?.Restore();
            }
            // If not deleted, do nothing (grade already exists and is active)
        }
        else
        {
            // No grade exists at all, create new one
            var grade = Grade.Create(gradeItem.Id, studentUserId, gradeItem.TotalPoints);
            await _unitOfWork.Repository<Grade, Guid>().AddAsync(grade, ct);
        }
    }

    private async Task IncrementAttendanceCountAsync(Guid attendanceId, CancellationToken ct)
    {
        var attendance = await _unitOfWork.Repository<Attendance, Guid>().GetByIdForUpdateAsync(attendanceId, ct);
        attendance?.IncrementAttendedCount();
    }

    private async Task DecrementAttendanceCountAsync(Guid attendanceId, CancellationToken ct)
    {
        var attendance = await _unitOfWork.Repository<Attendance, Guid>().GetByIdForUpdateAsync(attendanceId, ct);
        attendance?.DecrementAttendedCount();
    }

    private async Task<Attendance> GetAttendanceOrThrowAsync(Guid attendanceId, Guid courseId, CancellationToken ct)
    {
        var attendance = await _unitOfWork.Repository<Attendance, Guid>().GetByIdAsync(attendanceId, ct);

        if (attendance is null || attendance.CourseId != courseId)
            throw NotFoundException.ForEntity<Attendance>(attendanceId);

        if (attendance.IsDeleted)
            throw new BusinessRuleException("AttendanceDeleted", "This attendance topic has been deleted.");

        return attendance;
    }

    private async Task<Domain.Entities.CourseManagement.CourseEnrollment> ResolveStudentByIdInCourseAsync(
        Guid courseId, string studentIdInCourse, CancellationToken ct)
    {
        var enrollments = await _enrollmentRepository.GetAcceptedEnrollmentsAsync(courseId, ct);
        var student = enrollments.FirstOrDefault(e =>
            e.StudentIdInCourse == studentIdInCourse && e.Role == CourseRole.Student);

        if (student is null)
            throw new NotFoundException($"No accepted student found with ID '{studentIdInCourse}' in this course.");

        var enrollment = await _enrollmentRepository.GetEnrollmentAsync(courseId, student.UserId, ct);
        if (enrollment is null || enrollment.IsDeleted)
            throw new NotFoundException($"No accepted student found with ID '{studentIdInCourse}' in this course.");

        return enrollment;
    }

    private static void EnsureStudentAccess(
        Domain.Entities.CourseManagement.Course course, Guid userId,
        Domain.Entities.CourseManagement.CourseEnrollment? enrollment)
    {
        if (course.CreatorId == userId)
            throw new ForbiddenException("Course creators cannot scan QR codes.");

        if (enrollment is null || enrollment.EnrollmentStatus != EnrollmentStatus.Accepted || enrollment.IsDeleted)
            throw new ForbiddenException("You must be an accepted student in this course to scan QR codes.");
    }

    private async Task SoftDeleteQRCodesAndScansAsync(Guid attendanceId, string deletedBy, CancellationToken ct)
    {
        var qrCodes = await _unitOfWork.Repository<QRCode, Guid>()
            .GetAsync(q => q.AttendanceId == attendanceId && !q.IsDeleted, ct);

        foreach (var qrCode in qrCodes)
        {
            var qrForUpdate = await _unitOfWork.Repository<QRCode, Guid>().GetByIdForUpdateAsync(qrCode.Id, ct);
            qrForUpdate?.MarkAsDeleted(deletedBy);

            var scans = await _unitOfWork.Repository<QRCodeScan, Guid>()
                .GetAsync(s => s.QRCodeId == qrCode.Id && !s.IsDeleted, ct);

            foreach (var scan in scans)
            {
                var scanForUpdate = await _unitOfWork.Repository<QRCodeScan, Guid>().GetByIdForUpdateAsync(scan.Id, ct);
                scanForUpdate?.MarkAsDeleted(deletedBy);
            }
        }
    }

    private async Task SoftDeleteGradeItemAndGradesAsync(Guid attendanceId, string deletedBy, CancellationToken ct)
    {
        var gradeItem = await _unitOfWork.Repository<GradeItem, Guid>()
            .GetFirstOrDefaultAsync(gi => gi.AttendanceId == attendanceId && !gi.IsDeleted, ct);

        if (gradeItem is null)
            return;

        var gradeItemForUpdate = await _unitOfWork.Repository<GradeItem, Guid>()
            .GetByIdForUpdateAsync(gradeItem.Id, ct);
        gradeItemForUpdate?.MarkAsDeleted(deletedBy);

        var grades = await _unitOfWork.Repository<Grade, Guid>()
            .GetAsync(g => g.GradeItemId == gradeItem.Id && !g.IsDeleted, ct);

        foreach (var grade in grades)
        {
            var gradeForUpdate = await _unitOfWork.Repository<Grade, Guid>().GetByIdForUpdateAsync(grade.Id, ct);
            gradeForUpdate?.MarkAsDeleted(deletedBy);
        }
    }

    private static string GenerateSecureCode()
    {
        const string chars = "ABCDEFGHJKLMNPQRSTUVWXYZ23456789";
        return RandomNumberGenerator.GetString(chars, 8);
    }

    #endregion
}
