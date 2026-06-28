using Greyboard.Domain.SharedKernel.Interfaces;
using Greyboard.Infrastructure.Persistence.Context;
using Greyboard.Infrastructure.Persistence.Identity;
using Microsoft.EntityFrameworkCore;

namespace Greyboard.Infrastructure.Persistence.Repositories;

public class GradeRepository : IGradeRepository
{
    private readonly ApplicationDbContext _context;

    public GradeRepository(ApplicationDbContext context)
    {
        _context = context;
    }

    public async Task<List<GradeBookGradeItemProjection>> GetGradeItemsForCourseAsync(
        Guid courseId, bool publishedOnly = false, CancellationToken cancellationToken = default)
    {
        var query = _context.GradeItems
            .AsNoTracking()
            .Where(gi => gi.CourseId == courseId && !gi.IsDeleted);

        if (publishedOnly)
            query = query.Where(gi => gi.IsPublished);

        return await query
            .OrderBy(gi => gi.OrderIndex)
            .Select(gi => new GradeBookGradeItemProjection(
                gi.Id,
                gi.Name,
                gi.TotalPoints,
                gi.OrderIndex,
                gi.Type.ToString(),
                gi.AssignmentId,
                gi.QuizId,
                gi.AttendanceId,
                gi.IsPublished))
            .ToListAsync(cancellationToken);
    }

    public async Task<List<GradeBookGradeProjection>> GetGradesForCourseAsync(
        Guid courseId, List<Guid> gradeItemIds, CancellationToken cancellationToken = default)
    {
        return await _context.Grades
            .AsNoTracking()
            .Where(g => gradeItemIds.Contains(g.GradeItemId) && !g.IsDeleted)
            .Select(g => new GradeBookGradeProjection(
                g.GradeItemId,
                g.StudentUserId,
                g.Score))
            .ToListAsync(cancellationToken);
    }

    public async Task<int> GetMaxOrderIndexAsync(Guid courseId, CancellationToken cancellationToken = default)
    {
        var maxIndex = await _context.GradeItems
            .AsNoTracking()
            .Where(gi => gi.CourseId == courseId && !gi.IsDeleted)
            .MaxAsync(gi => (int?)gi.OrderIndex, cancellationToken);

        return maxIndex ?? -1;
    }
}
