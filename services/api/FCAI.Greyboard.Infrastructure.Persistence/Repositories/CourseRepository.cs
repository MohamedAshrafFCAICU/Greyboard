using FCAI.Greyboard.Domain.Repositories;
using Greyboard.Domain.Entities.CourseManagement;
using Greyboard.Domain.Entities.CourseManagement.Enums;
using Greyboard.Infrastructure.Persistence.Context;
using Greyboard.Infrastructure.Persistence.Identity;
using Microsoft.EntityFrameworkCore;

namespace Greyboard.Infrastructure.Persistence.Repositories;

public class CourseRepository : ICourseRepository
{
    private readonly ApplicationDbContext _context;

    public CourseRepository(ApplicationDbContext context)
    {
        _context = context;
    }

    public async Task<List<CourseListProjection>> GetEnrolledCoursesAsync(
        Guid userId,
        string? search = null,
        CancellationToken cancellationToken = default)
    {
        var query = from c in _context.Courses
                    join u in _context.Users on c.CreatorId equals u.Id
                    join ce in _context.CourseEnrollments
                        .Where(e => e.UserId == userId && e.EnrollmentStatus == EnrollmentStatus.Accepted)
                        on c.Id equals ce.CourseId into enrollments
                    from ce in enrollments.DefaultIfEmpty()
                    where c.Status == CourseStatus.Active
                          && (c.CreatorId == userId || ce != null)
                    select new { c, CreatorName = u.FirstName + " " + u.LastName, EnrollmentRole = ce != null ? (CourseRole?)ce.Role : null, EnrollmentDate = ce != null ? (DateTime?)ce.CreatedOn : null };

        if (!string.IsNullOrWhiteSpace(search))
        {
            var term = search.Trim().ToLower();
            query = query.Where(x =>
                x.c.CourseName.ToLower().Contains(term)
                || (x.c.CourseCode != null && x.c.CourseCode.ToLower().Contains(term))
                || x.CreatorName.ToLower().Contains(term));
        }

        query = query.OrderByDescending(x => x.EnrollmentDate);

        var results = await query
            .AsNoTracking()
            .Select(x => new CourseListProjection(
                x.c.Id,
                x.c.CourseName,
                x.c.CourseCode,
                x.c.Description,
                x.c.CoverImageUrl,
                x.c.NumberOfStudentsEnrolled,
                x.c.CreatorId,
                x.CreatorName,
                x.EnrollmentRole,
                x.EnrollmentDate,
                x.c.IdGenType,
                x.c.AllowDownloads,
                x.c.RestrictToSingleDevice))
            .ToListAsync(cancellationToken);

        return results;
    }

    public async Task<(List<CourseListProjection> Items, int TotalCount)> GetPublicCoursesNotEnrolledAsync(
        Guid userId,
        string? search,
        int pageIndex,
        int pageSize,
        CancellationToken cancellationToken = default)
    {
        var enrolledCourseIds = _context.CourseEnrollments
            .Where(e => e.UserId == userId
                        && (e.EnrollmentStatus == EnrollmentStatus.Accepted || e.EnrollmentStatus == EnrollmentStatus.Pending))
            .Select(e => e.CourseId);

        var query = from c in _context.Courses
                    join u in _context.Users on c.CreatorId equals u.Id
                    where c.Visibility == CourseVisibility.Public
                          && c.Status == CourseStatus.Active
                          && c.CreatorId != userId
                          && !enrolledCourseIds.Contains(c.Id)
                    select new { c, CreatorName = u.FirstName + " " + u.LastName };

        if (!string.IsNullOrWhiteSpace(search))
        {
            var term = search.Trim().ToLower();
            query = query.Where(x =>
                x.c.CourseName.ToLower().Contains(term)
                || (x.c.CourseCode != null && x.c.CourseCode.ToLower().Contains(term))
                || x.CreatorName.ToLower().Contains(term));
        }

        var totalCount = await query.CountAsync(cancellationToken);

        var items = await query
            .OrderBy(x => x.c.CourseName)
            .Skip((pageIndex - 1) * pageSize)
            .Take(pageSize)
            .AsNoTracking()
            .Select(x => new CourseListProjection(
                x.c.Id,
                x.c.CourseName,
                x.c.CourseCode,
                x.c.Description,
                x.c.CoverImageUrl,
                x.c.NumberOfStudentsEnrolled,
                x.c.CreatorId,
                x.CreatorName,
                null,
                null,
                x.c.IdGenType,
                x.c.AllowDownloads,
                x.c.RestrictToSingleDevice))
            .ToListAsync(cancellationToken);

        return (items, totalCount);
    }

    public async Task<List<CourseListProjection>> GetArchivedEnrolledCoursesAsync(
        Guid userId,
        string? search = null,
        CancellationToken cancellationToken = default)
    {
        var query = from c in _context.Courses
                    join u in _context.Users on c.CreatorId equals u.Id
                    join ce in _context.CourseEnrollments
                        .Where(e => e.UserId == userId && e.EnrollmentStatus == EnrollmentStatus.Accepted)
                        on c.Id equals ce.CourseId into enrollments
                    from ce in enrollments.DefaultIfEmpty()
                    where c.Status == CourseStatus.Archived
                          && (c.CreatorId == userId || ce != null)
                    select new { c, CreatorName = u.FirstName + " " + u.LastName, EnrollmentRole = ce != null ? (CourseRole?)ce.Role : null, EnrollmentDate = ce != null ? (DateTime?)ce.CreatedOn : null };

        if (!string.IsNullOrWhiteSpace(search))
        {
            var term = search.Trim().ToLower();
            query = query.Where(x =>
                x.c.CourseName.ToLower().Contains(term)
                || (x.c.CourseCode != null && x.c.CourseCode.ToLower().Contains(term))
                || x.CreatorName.ToLower().Contains(term));
        }

        query = query.OrderBy(x => x.c.CourseName);

        var results = await query
            .AsNoTracking()
            .Select(x => new CourseListProjection(
                x.c.Id,
                x.c.CourseName,
                x.c.CourseCode,
                x.c.Description,
                x.c.CoverImageUrl,
                x.c.NumberOfStudentsEnrolled,
                x.c.CreatorId,
                x.CreatorName,
                x.EnrollmentRole,
                x.EnrollmentDate,
                x.c.IdGenType,
                x.c.AllowDownloads,
                x.c.RestrictToSingleDevice))
            .ToListAsync(cancellationToken);

        return results;
    }
}
