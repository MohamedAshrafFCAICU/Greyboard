using FCAI.Greyboard.Domain.Entities.Classwork.Attendance;
using FCAI.Greyboard.Domain.Repositories;
using Greyboard.Infrastructure.Persistence.Context;
using Greyboard.Infrastructure.Persistence.Identity;
using Microsoft.EntityFrameworkCore;

namespace Greyboard.Infrastructure.Persistence.Repositories;

public class AttendanceRepository : IAttendanceRepository
{
    private readonly ApplicationDbContext _context;

    public AttendanceRepository(ApplicationDbContext context)
    {
        _context = context;
    }

    public async Task<List<AttendanceWithScansProjection>> GetAllAttendancesWithScansAsync(
        Guid courseId, CancellationToken cancellationToken = default)
    {
        var attendances = await _context.Attendances
            .AsNoTracking()
            .Where(a => a.CourseId == courseId && !a.IsDeleted)
            .OrderByDescending(a => a.CreatedOn)
            .ToListAsync(cancellationToken);

        var attendanceIds = attendances.Select(a => a.Id).ToList();

        var scans = await _context.QRCodeScans
            .AsNoTracking()
            .Where(s => !s.IsDeleted)
            .Join(
                _context.QRCodes.Where(q => attendanceIds.Contains(q.AttendanceId) && !q.IsDeleted),
                s => s.QRCodeId,
                q => q.Id,
                (s, q) => new { Scan = s, q.AttendanceId })
            .Join(
                _context.Set<ApplicationUser>(),
                sq => sq.Scan.StudentUserId,
                u => u.Id,
                (sq, u) => new { sq.Scan, sq.AttendanceId, User = u })
            .GroupJoin(
                _context.CourseEnrollments.Where(e => e.CourseId == courseId),
                squ => squ.User.Id,
                e => e.UserId,
                (squ, enrollments) => new { squ.Scan, squ.AttendanceId, squ.User, Enrollments = enrollments })
            .SelectMany(
                x => x.Enrollments.DefaultIfEmpty(),
                (x, e) => new
                {
                    x.Scan.Id,
                    x.AttendanceId,
                    StudentUserId = x.User.Id,
                    StudentIdInCourse = e != null ? e.StudentIdInCourse : null,
                    StudentFullName = x.User.FirstName + " " + x.User.LastName
                })
            .ToListAsync(cancellationToken);

        var scansByAttendance = scans
            .GroupBy(s => s.AttendanceId)
            .ToDictionary(g => g.Key, g => g
                .GroupBy(s => s.StudentUserId)
                .Select(sg => sg.First())
                .Select(s => new AttendanceScanProjection(
                    s.Id,
                    s.StudentUserId,
                    s.StudentIdInCourse,
                    s.StudentFullName))
                .ToList());

        var gradeItems = await _context.GradeItems
            .AsNoTracking()
            .Where(gi => gi.CourseId == courseId && gi.AttendanceId != null && !gi.IsDeleted)
            .ToListAsync(cancellationToken);
        var gradeItemMap = gradeItems.ToDictionary(gi => gi.AttendanceId!.Value, gi => gi);

        return attendances.Select(a =>
        {
            var hasGradeItem = gradeItemMap.TryGetValue(a.Id, out var gi);
            return new AttendanceWithScansProjection(
                a.Id,
                a.TopicName,
                scansByAttendance.TryGetValue(a.Id, out var attendanceScans) ? attendanceScans.Count : 0,
                hasGradeItem ? gi!.TotalPoints : 0,
                hasGradeItem && gi!.IsPublished,
                scansByAttendance.TryGetValue(a.Id, out var scansForAttendance) ? scansForAttendance : []
            );
        }).ToList();
    }

    public async Task<List<AttendanceScanProjection>> GetScansByAttendanceIdAsync(
        Guid attendanceId, CancellationToken cancellationToken = default)
    {
        var attendance = await _context.Attendances
            .AsNoTracking()
            .FirstOrDefaultAsync(a => a.Id == attendanceId, cancellationToken);

        if (attendance is null)
            return [];

        var results = await _context.QRCodeScans
            .AsNoTracking()
            .Where(s => !s.IsDeleted)
            .Join(
                _context.QRCodes.Where(q => q.AttendanceId == attendanceId && !q.IsDeleted),
                s => s.QRCodeId,
                q => q.Id,
                (s, q) => s)
            .Join(
                _context.Set<ApplicationUser>(),
                s => s.StudentUserId,
                u => u.Id,
                (s, u) => new { Scan = s, User = u })
            .GroupJoin(
                _context.CourseEnrollments.Where(e => e.CourseId == attendance.CourseId),
                su => su.User.Id,
                e => e.UserId,
                (su, enrollments) => new { su.Scan, su.User, Enrollments = enrollments })
            .SelectMany(
                x => x.Enrollments.DefaultIfEmpty(),
                (x, e) => new
                {
                    ScanId = x.Scan.Id,
                    StudentUserId = x.User.Id,
                    StudentIdInCourse = e != null ? e.StudentIdInCourse : null,
                    StudentFullName = x.User.FirstName + " " + x.User.LastName
                })
            .ToListAsync(cancellationToken);

        return results
            .GroupBy(r => r.StudentUserId)
            .Select(g => g.First())
            .Select(r => new AttendanceScanProjection(
                r.ScanId,
                r.StudentUserId,
                r.StudentIdInCourse,
                r.StudentFullName))
            .ToList();
    }

    public async Task<QRCodeScan?> GetStudentScanForAttendanceAsync(
        Guid attendanceId, Guid studentUserId, CancellationToken cancellationToken = default)
    {
        return await _context.QRCodeScans
            .Where(s => s.StudentUserId == studentUserId)
            .Join(
                _context.QRCodes.Where(q => q.AttendanceId == attendanceId && !q.IsDeleted),
                s => s.QRCodeId,
                q => q.Id,
                (s, q) => s)
            .FirstOrDefaultAsync(cancellationToken);
    }

    public async Task<QRCode?> GetQRCodeByCodeAsync(string code, CancellationToken cancellationToken = default)
    {
        return await _context.QRCodes
            .AsNoTracking()
            .FirstOrDefaultAsync(q => q.GeneratedCode == code && !q.IsDeleted, cancellationToken);
    }

    public async Task<QRCode?> GetMostRecentQRCodeForAttendanceAsync(
        Guid attendanceId, CancellationToken cancellationToken = default)
    {
        return await _context.QRCodes
            .AsNoTracking()
            .Where(q => q.AttendanceId == attendanceId && !q.IsDeleted)
            .OrderByDescending(q => q.CreatedOn)
            .FirstOrDefaultAsync(cancellationToken);
    }
}
