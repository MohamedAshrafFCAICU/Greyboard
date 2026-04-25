using Greyboard.Domain.Entities.CourseManagement;
using Greyboard.Domain.Entities.CourseManagement.Enums;
using Greyboard.Domain.SharedKernel.Interfaces;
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

    public async Task<List<EnrollmentMemberProjection>> GetAcceptedEnrollmentsAsync(Guid courseId, CancellationToken cancellationToken = default)
    {
        return await (from e in _context.CourseEnrollments
                      join u in _context.Users on e.UserId equals u.Id
                      where e.CourseId == courseId && e.EnrollmentStatus == EnrollmentStatus.Accepted
                      orderby e.Role, u.FirstName, u.LastName
                      select new EnrollmentMemberProjection(
                          u.FirstName,
                          u.LastName,
                          u.Email ?? string.Empty,
                          u.PictureUrl,
                          e.StudentIdInCourse,
                          e.Role,
                          e.CreatedOn))
            .AsNoTracking()
            .ToListAsync(cancellationToken);
    }

    public async Task<List<PendingEnrollmentProjection>> GetPendingEnrollmentsAsync(Guid courseId, CancellationToken cancellationToken = default)
    {
        return await (from e in _context.CourseEnrollments
                      join u in _context.Users on e.UserId equals u.Id
                      where e.CourseId == courseId && e.EnrollmentStatus == EnrollmentStatus.Pending
                      orderby e.CreatedOn
                      select new PendingEnrollmentProjection(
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
            .Where(e => e.CourseId == courseId && e.EnrollmentStatus == EnrollmentStatus.Pending)
            .OrderBy(e => e.CreatedOn)
            .ToListAsync(cancellationToken);
    }
}


 

