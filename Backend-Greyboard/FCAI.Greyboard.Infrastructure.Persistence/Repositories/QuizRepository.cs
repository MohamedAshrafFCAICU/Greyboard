using Greyboard.Domain.Entities.Classwork;
using Greyboard.Domain.SharedKernel.Interfaces;
using Greyboard.Infrastructure.Persistence.Context;
using Microsoft.EntityFrameworkCore;

namespace Greyboard.Infrastructure.Persistence.Repositories;

public class QuizRepository : IQuizRepository
{
    private readonly ApplicationDbContext _context;

    public QuizRepository(ApplicationDbContext context)
    {
        _context = context;
    }

    public async Task<Quiz?> GetQuizWithQuestionsAndOptionsAsync(Guid quizId, CancellationToken cancellationToken = default)
    {
        return await _context.Quizzes
            .AsNoTracking()
            .Include(q => q.Questions)
                .ThenInclude(q => q.Options)
            .FirstOrDefaultAsync(q => q.Id == quizId, cancellationToken);
    }

    public async Task<Quiz?> GetQuizWithQuestionsAndOptionsForUpdateAsync(Guid quizId, CancellationToken cancellationToken = default)
    {
        return await _context.Quizzes
            .Include(q => q.Questions)
                .ThenInclude(q => q.Options)
            .FirstOrDefaultAsync(q => q.Id == quizId, cancellationToken);
    }

    public async Task<List<Quiz>> GetQuizzesByCourseIdAsync(Guid courseId, CancellationToken cancellationToken = default)
    {
        return await _context.Quizzes
            .AsNoTracking()
            .Where(q => q.CourseId == courseId && !q.IsDeleted)
            .OrderByDescending(q => q.CreatedOn)
            .ToListAsync(cancellationToken);
    }

    public async Task<List<QuizSubmissionStatusProjection>> GetQuizSubmissionStatusesAsync(Guid courseId, Guid studentUserId, CancellationToken cancellationToken = default)
    {
        return await _context.QuizSubmissions
            .AsNoTracking()
            .Where(s => s.StudentUserId == studentUserId && !s.IsDeleted)
            .Join(
                _context.Quizzes.Where(q => q.CourseId == courseId && !q.IsDeleted),
                s => s.QuizId,
                q => q.Id,
                (s, q) => new QuizSubmissionStatusProjection(q.Id, true))
            .Distinct()
            .ToListAsync(cancellationToken);
    }
}
