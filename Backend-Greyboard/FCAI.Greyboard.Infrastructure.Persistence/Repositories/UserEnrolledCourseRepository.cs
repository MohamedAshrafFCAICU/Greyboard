using Greyboard.Domain.Entities.CourseManagement.Enums;
using Greyboard.Domain.SharedKernel.Interfaces;
using Greyboard.Infrastructure.Persistence.Context;
using Microsoft.EntityFrameworkCore;

namespace Greyboard.Infrastructure.Persistence.Repositories;

public class UserEnrolledCourseRepository : IUserEnrolledCourseRepository
{
    private readonly ApplicationDbContext _context;

    public UserEnrolledCourseRepository(ApplicationDbContext context)
    {
        _context = context;
    }

    public async Task<List<Guid>> GetUserCourseIdsAsync(Guid userId, CancellationToken cancellationToken = default)
    {
        var enrolledCourseIds = await _context.CourseEnrollments
            .AsNoTracking()
            .Where(e => e.UserId == userId
                && e.EnrollmentStatus == EnrollmentStatus.Accepted
                && !e.IsDeleted)
            .Select(e => e.CourseId)
            .ToListAsync(cancellationToken);

        var createdCourseIds = await _context.Courses
            .AsNoTracking()
            .Where(c => c.CreatorId == userId && !c.IsDeleted)
            .Select(c => c.Id)
            .ToListAsync(cancellationToken);

        return enrolledCourseIds.Union(createdCourseIds).Distinct().ToList();
    }
}
