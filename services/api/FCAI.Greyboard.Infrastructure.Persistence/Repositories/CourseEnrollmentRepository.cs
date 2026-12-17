using FCAI.Greyboard.Domain.Repositories;
using Greyboard.Domain.Entities.CourseManagement;
using Greyboard.Domain.Entities.CourseManagement.Enums;
using Greyboard.Infrastructure.Persistence.Context;
using Microsoft.EntityFrameworkCore;

namespace Greyboard.Infrastructure.Persistence.Repositories;

public class CourseEnrollmentRepository : ICourseEnrollmentRepository
{
    private readonly ApplicationDbContext _context;

    public CourseEnrollmentRepository(ApplicationDbContext context)
    {
        _context = context;
    }

    public async Task<CourseEnrollment?> GetEnrollmentAsync(Guid courseId, Guid userId, CancellationToken cancellationToken = default)
    {
        return await _context.CourseEnrollments
            .AsNoTracking()
            .FirstOrDefaultAsync(e => e.CourseId == courseId && e.UserId == userId, cancellationToken);
    }

    public async Task<CourseEnrollment?> GetEnrollmentForUpdateAsync(Guid courseId, Guid userId, CancellationToken cancellationToken = default)
    {
        return await _context.CourseEnrollments
            .FirstOrDefaultAsync(e => e.CourseId == courseId && e.UserId == userId, cancellationToken);
    }

    public async Task<CourseEnrollment?> GetEnrollmentIncludingDeletedAsync(Guid courseId, Guid userId, CancellationToken cancellationToken = default)
    {
        return await _context.CourseEnrollments
            .IgnoreQueryFilters()
            .AsNoTracking()
            .FirstOrDefaultAsync(e => e.CourseId == courseId && e.UserId == userId, cancellationToken);
    }

    public async Task<CourseEnrollment?> GetEnrollmentIncludingDeletedForUpdateAsync(Guid courseId, Guid userId, CancellationToken cancellationToken = default)
    {
        return await _context.CourseEnrollments
            .IgnoreQueryFilters()
            .FirstOrDefaultAsync(e => e.CourseId == courseId && e.UserId == userId, cancellationToken);
    }

    public async Task<List<EnrollmentMemberProjection>> GetAcceptedEnrollmentsAsync(Guid courseId, CancellationToken cancellationToken = default)
    {
        return await (from e in _context.CourseEnrollments
                      join u in _context.Users on e.UserId equals u.Id
                      where e.CourseId == courseId && e.EnrollmentStatus == EnrollmentStatus.Accepted && !e.IsDeleted
                      orderby e.Role, u.FirstName, u.LastName
                      select new EnrollmentMemberProjection(
                          e.UserId,
                          u.FirstName,
                          u.LastName,
                          u.Email ?? string.Empty,
                          u.PictureUrl,
                          e.StudentIdInCourse,
                          e.Role,
                          e.CreatedOn,
                          e.BoundDeviceName,
                          e.BoundDevicePlatform,
                          e.DeviceBoundAt))
            .AsNoTracking()
            .ToListAsync(cancellationToken);
    }

    public async Task<List<PendingEnrollmentProjection>> GetPendingEnrollmentsAsync(Guid courseId, CancellationToken cancellationToken = default)
    {
        return await (from e in _context.CourseEnrollments
                      join u in _context.Users on e.UserId equals u.Id
                      where e.CourseId == courseId && e.EnrollmentStatus == EnrollmentStatus.Pending && !e.IsDeleted
                      orderby e.CreatedOn
                      select new PendingEnrollmentProjection(
                          e.UserId,
                          u.FirstName,
                          u.LastName,
                          u.Email ?? string.Empty,
                          u.PictureUrl,
                          e.StudentIdInCourse,
                          e.CreatedOn))
            .AsNoTracking()
            .ToListAsync(cancellationToken);
    }

    public async Task<List<CourseEnrollment>> GetPendingEnrollmentsForUpdateAsync(Guid courseId, CancellationToken cancellationToken = default)
    {
        return await _context.CourseEnrollments
            .Where(e => e.CourseId == courseId && e.EnrollmentStatus == EnrollmentStatus.Pending && !e.IsDeleted)
            .OrderBy(e => e.CreatedOn)
            .ToListAsync(cancellationToken);
    }

    public async Task AddAsync(CourseEnrollment enrollment, CancellationToken cancellationToken = default)
    {
        await _context.CourseEnrollments.AddAsync(enrollment, cancellationToken);
    }

    public async Task<int> GetMaxAutoStudentIdAsync(Guid courseId, CancellationToken cancellationToken = default)
    {
        var maxId = await _context.CourseEnrollments
            .Where(e => e.CourseId == courseId
                        && e.StudentIdInCourse != null
                        && e.Role == CourseRole.Student)
            .Select(e => e.StudentIdInCourse!)
            .ToListAsync(cancellationToken);

        if (maxId.Count == 0)
            return 0;

        return maxId
            .Select(id => int.TryParse(id, out var parsed) ? parsed : 0)
            .Max();
    }

    public async Task<bool> IsStudentIdInUseAsync(Guid courseId, string studentId, CancellationToken cancellationToken = default)
    {
        return await _context.CourseEnrollments
            .AnyAsync(e => e.CourseId == courseId
                && e.StudentIdInCourse == studentId
                && !e.IsDeleted
                && e.EnrollmentStatus != EnrollmentStatus.Left
                && e.EnrollmentStatus != EnrollmentStatus.Rejected, cancellationToken);
    }

    public async Task<List<CourseEnrollment>> GetEnrollmentsByUserIdsForUpdateAsync(Guid courseId, List<Guid> userIds, CancellationToken cancellationToken = default)
    {
        return await _context.CourseEnrollments
            .Where(e => e.CourseId == courseId && userIds.Contains(e.UserId))
            .OrderBy(e => e.CreatedOn)
            .ToListAsync(cancellationToken);
    }

    public async Task<List<CourseEnrollment>> GetAllActiveEnrollmentsForUpdateAsync(Guid courseId, CancellationToken cancellationToken = default)
    {
        return await _context.CourseEnrollments
            .Where(e => e.CourseId == courseId && !e.IsDeleted)
            .ToListAsync(cancellationToken);
    }
}
