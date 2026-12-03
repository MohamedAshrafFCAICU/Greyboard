using FCAI.Greyboard.Domain.Entities.Classwork.Grade;
using FCAI.Greyboard.Domain.Entities.Classwork.Grade.Enums;
using FCAI.Greyboard.Domain.Entities.Classwork.Quiz;
using FCAI.Greyboard.Domain.Entities.Classwork.Quiz.Enums;
using FCAI.Greyboard.Domain.Repositories;
using Greyboard.Infrastructure.Persistence.Context;
using Greyboard.Infrastructure.Persistence.Identity;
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
            .Include(q => q.GradeItem)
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
            .Include(q => q.GradeItem)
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

    public async Task<List<Quiz>> GetPendingQuizzesReadyToLaunchAsync(DateTime currentTime, CancellationToken cancellationToken = default)
    {
        return await _context.Quizzes
            .Include(q => q.Questions)
            .Where(q => !q.IsDeleted
                && q.Status == QuizStatus.Pending
                && q.StartDateTime <= currentTime)
            .Join(
                _context.Courses.Where(c => !c.IsDeleted),
                q => q.CourseId,
                c => c.Id,
                (q, c) => q)
            .ToListAsync(cancellationToken);
    }

    public async Task<List<Quiz>> GetLaunchedQuizzesReadyToEndAsync(DateTime currentTime, int graceMinutes, CancellationToken cancellationToken = default)
    {
        return await _context.Quizzes
            .Where(q => !q.IsDeleted
                && q.Status == QuizStatus.Launched
                && currentTime > q.StartDateTime.AddMinutes(q.DurationMinutes + graceMinutes))
            .Join(
                _context.Courses.Where(c => !c.IsDeleted),
                q => q.CourseId,
                c => c.Id,
                (q, c) => q)
            .ToListAsync(cancellationToken);
    }

    public async Task<bool> HasStudentSubmittedAsync(Guid quizId, Guid studentUserId, CancellationToken cancellationToken = default)
    {
        return await _context.QuizSubmissions
            .AsNoTracking()
            .AnyAsync(s => s.QuizId == quizId && s.StudentUserId == studentUserId && !s.IsDeleted, cancellationToken);
    }

    public async Task<List<QuizSubmissionListProjection>> GetSubmissionsByQuizIdAsync(Guid quizId, CancellationToken cancellationToken = default)
    {
        var gradeItem = await _context.GradeItems
            .AsNoTracking()
            .FirstOrDefaultAsync(gi => gi.QuizId == quizId && !gi.IsDeleted, cancellationToken);

        var results = await _context.QuizSubmissions
            .AsNoTracking()
            .Where(s => s.QuizId == quizId && !s.IsDeleted)
            .Join(
                _context.Set<ApplicationUser>(),
                s => s.StudentUserId,
                u => u.Id,
                (s, u) => new { Submission = s, User = u })
            .GroupJoin(
                _context.CourseEnrollments,
                su => new { CourseId = _context.Quizzes.Where(q => q.Id == quizId).Select(q => q.CourseId).FirstOrDefault(), UserId = su.User.Id },
                e => new { e.CourseId, e.UserId },
                (su, enrollments) => new { su.Submission, su.User, Enrollments = enrollments })
            .SelectMany(
                x => x.Enrollments.DefaultIfEmpty(),
                (x, e) => new 
                {
                    SubmissionId = x.Submission.Id,
                    StudentUserId = x.User.Id,
                    StudentFullName = x.User.FirstName + " " + x.User.LastName,
                    StudentIdInCourse = e != null ? e.StudentIdInCourse : null,
                    SubmissionDateTime = x.Submission.SubmissionDateTime
                })
            .OrderByDescending(s => s.SubmissionDateTime)
            .ToListAsync(cancellationToken);

        var grades = new List<Grade>();
        if (gradeItem is not null)
        {
            grades = await _context.Grades
                .AsNoTracking()
                .Where(g => g.GradeItemId == gradeItem.Id && !g.IsDeleted)
                .ToListAsync(cancellationToken);
        }

        return results.Select(x => 
        {
            var grade = grades.FirstOrDefault(g => g.StudentUserId == x.StudentUserId);
            return new QuizSubmissionListProjection(
                x.SubmissionId,
                x.StudentFullName,
                x.StudentIdInCourse,
                x.SubmissionDateTime,
                grade?.GradingStatus.ToString() ?? GradingStatus.Pending.ToString());
        }).ToList();
    }

    public async Task<QuizSubmissionDetailProjection?> GetSubmissionDetailAsync(Guid submissionId, CancellationToken cancellationToken = default)
    {
        var submission = await _context.QuizSubmissions
            .AsNoTracking()
            .Where(s => s.Id == submissionId && !s.IsDeleted)
            .Join(
                _context.Set<ApplicationUser>(),
                s => s.StudentUserId,
                u => u.Id,
                (s, u) => new { Submission = s, User = u })
            .FirstOrDefaultAsync(cancellationToken);

        if (submission is null)
            return null;

        var quiz = await _context.Quizzes
            .AsNoTracking()
            .FirstOrDefaultAsync(q => q.Id == submission.Submission.QuizId, cancellationToken);

        if (quiz is null)
            return null;

        var enrollment = await _context.CourseEnrollments
            .AsNoTracking()
            .FirstOrDefaultAsync(e => e.CourseId == quiz.CourseId && e.UserId == submission.User.Id, cancellationToken);

        var questions = await _context.QuizQuestions
            .AsNoTracking()
            .Where(q => q.QuizId == quiz.Id && !q.IsDeleted)
            .Include(q => q.Options)
            .OrderBy(q => q.OrderIndex)
            .ToListAsync(cancellationToken);

        var answers = await _context.QuestionAnswers
            .AsNoTracking()
            .Where(a => a.QuizSubmissionId == submissionId && !a.IsDeleted)
            .ToListAsync(cancellationToken);

        var answerMap = answers.ToDictionary(a => a.QuizQuestionId);

        var questionProjections = questions.Select(q =>
        {
            answerMap.TryGetValue(q.Id, out var answer);

            return new QuizSubmissionQuestionProjection(
                q.Id,
                q.OrderIndex,
                q.QuestionType.ToString(),
                q.Points,
                q.QuestionText,
                q.AttachmentPath,
                q.CorrectOptionIndex,
                q.CorrectAnswer,
                q.Options.OrderBy(o => o.OrderIndex).Select(o => new QuizSubmissionOptionProjection(
                    o.Id,
                    o.OrderIndex,
                    o.OptionText,
                    o.IsCorrect)).ToList(),
                answer is not null
                    ? new QuizSubmissionAnswerProjection(
                        answer.Id,
                        answer.ChosenOptionIndex,
                        answer.TextAnswer,
                        answer.Score,
                        answer.IsCorrect)
                    : null);
        }).ToList();

        var gradeItem = await _context.GradeItems
            .AsNoTracking()
            .FirstOrDefaultAsync(gi => gi.QuizId == quiz.Id && !gi.IsDeleted, cancellationToken);

        Grade? grade = null;
        if (gradeItem is not null)
        {
            grade = await _context.Grades
                .AsNoTracking()
                .FirstOrDefaultAsync(g => g.GradeItemId == gradeItem.Id && g.StudentUserId == submission.User.Id && !g.IsDeleted, cancellationToken);
        }

        return new QuizSubmissionDetailProjection(
            submission.Submission.Id,
            submission.User.FirstName + " " + submission.User.LastName,
            enrollment?.StudentIdInCourse,
            submission.Submission.SubmissionDateTime,
            grade?.Score,
            grade?.GradingStatus.ToString() ?? GradingStatus.Pending.ToString(),
            questionProjections);
    }

    public async Task<CheatingReportProjection?> GetCheatingReportBySubmissionIdAsync(Guid submissionId, CancellationToken cancellationToken = default)
    {
        var result = await _context.CheatingDetectionReports
            .AsNoTracking()
            .Where(r => r.QuizSubmissionId == submissionId && !r.IsDeleted)
            .Join(
                _context.QuizSubmissions.Where(s => !s.IsDeleted),
                r => r.QuizSubmissionId,
                s => s.Id,
                (r, s) => new { Report = r, Submission = s })
            .Join(
                _context.Set<ApplicationUser>(),
                rs => rs.Submission.StudentUserId,
                u => u.Id,
                (rs, u) => new { rs.Report, rs.Submission, User = u })
            .FirstOrDefaultAsync(cancellationToken);

        if (result is null)
            return null;

        var quiz = await _context.Quizzes
            .AsNoTracking()
            .FirstOrDefaultAsync(q => q.Id == result.Submission.QuizId, cancellationToken);

        var enrollment = quiz is not null
            ? await _context.CourseEnrollments
                .AsNoTracking()
                .FirstOrDefaultAsync(e => e.CourseId == quiz.CourseId && e.UserId == result.User.Id, cancellationToken)
            : null;

        return new CheatingReportProjection(
            result.Submission.Id,
            result.User.FirstName + " " + result.User.LastName,
            enrollment?.StudentIdInCourse,
            result.Report.RiskScore,
            result.Report.SuspiciousBehavior,
            result.Report.DetectedObjects,
            result.Report.ReportJson);
    }
}
