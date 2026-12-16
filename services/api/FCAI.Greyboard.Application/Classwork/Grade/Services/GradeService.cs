using ClosedXML.Excel;
using Greyboard.Application.Abstractions.Admin.Services;
using Greyboard.Application.Abstractions.Classwork.DTOs;
using Greyboard.Application.Abstractions.Classwork.Services;
using Greyboard.Application.Abstractions.UserManagement.Services;
using Greyboard.Application.Abstractions.Notifications.Services;
using INotificationService = Greyboard.Application.Abstractions.Notifications.Services.INotificationService;
using NotificationType = Greyboard.Domain.Entities.Notifications.Enums.NotificationType;
using Greyboard.Application.CourseManagement.Helpers;
using Greyboard.Application.SharedKernel.Exceptions;
using Greyboard.Domain.Entities.CourseManagement.Enums;
using Greyboard.Domain.Entities.Notifications;
using Greyboard.Domain.Entities.Notifications.Enums;
using Greyboard.Domain.Entities.Admin.Enums;
using FCAI.Greyboard.Domain.Entities.Classwork.Assignment;
using FCAI.Greyboard.Domain.Entities.Classwork.Grade;
using FCAI.Greyboard.Domain.Entities.Classwork.Quiz;
using FCAI.Greyboard.Domain.Entities.Classwork.Grade.Enums;
using FCAI.Greyboard.Domain.Repositories;

namespace Greyboard.Application.Classwork.Services;

public class GradeService : IGradeService
{
    private readonly IUnitOfWork _unitOfWork;
    private readonly ICourseEnrollmentRepository _enrollmentRepository;
    private readonly IGradeRepository _gradeRepository;
    private readonly IIdentityService _identityService;
    private readonly IAuditLogger _auditLogger;
    private readonly INotificationService _notificationService;

    public GradeService(
        IUnitOfWork unitOfWork,
        ICourseEnrollmentRepository enrollmentRepository,
        IGradeRepository gradeRepository,
        IIdentityService identityService,
        IAuditLogger auditLogger,
        INotificationService notificationService)
    {
        _unitOfWork = unitOfWork;
        _enrollmentRepository = enrollmentRepository;
        _gradeRepository = gradeRepository;
        _identityService = identityService;
        _auditLogger = auditLogger;
        _notificationService = notificationService;
    }

    private async Task<string> GetUserNameAsync(Guid userId, CancellationToken cancellationToken)
    {
        try
        {
            var profile = await _identityService.GetUserProfileAsync(userId, cancellationToken);
            return $"{profile.FirstName} {profile.LastName}".Trim();
        }
        catch
        {
            return "Unknown User";
        }
    }

    #region Feature 1: AssignQuestionAnswerGrade

    public async Task AssignQuestionAnswerGradeAsync(
        Guid courseId, Guid quizId, Guid submissionId, Guid answerId,
        Guid userId, AssignQuestionAnswerGradeRequest request,
        CancellationToken cancellationToken = default)
    {
        var course = await CourseHelper.GetCourseOrThrowAsync(_unitOfWork, courseId, cancellationToken);
        var enrollment = await CourseHelper.GetEnrollmentIfNotCreatorAsync(_enrollmentRepository, course, userId, cancellationToken);
        CourseHelper.EnsureInstructorAccess(course, userId, enrollment);

        var quiz = await _unitOfWork.Repository<Quiz, Guid>().GetByIdAsync(quizId, cancellationToken);
        if (quiz is null || quiz.CourseId != courseId || quiz.IsDeleted)
            throw NotFoundException.ForEntity<Quiz>(quizId);

        var submission = await _unitOfWork.Repository<QuizSubmission, Guid>().GetByIdAsync(submissionId, cancellationToken);
        if (submission is null || submission.QuizId != quizId || submission.IsDeleted)
            throw NotFoundException.ForEntity<QuizSubmission>(submissionId);

        var answer = await _unitOfWork.Repository<QuestionAnswer, Guid>().GetByIdForUpdateAsync(answerId, cancellationToken);
        if (answer is null || answer.QuizSubmissionId != submissionId || answer.IsDeleted)
            throw NotFoundException.ForEntity<QuestionAnswer>(answerId);

        var question = await _unitOfWork.Repository<QuizQuestion, Guid>().GetByIdAsync(answer.QuizQuestionId, cancellationToken);
        if (question is null)
            throw new NotFoundException("The question for this answer was not found.");

        if (request.Score > question.Points)
            throw new BusinessRuleException("ScoreExceedsPoints", $"Score ({request.Score}) cannot exceed the question's points ({question.Points}).");

        answer.GradeAnswer(request.Score, request.Score >= question.Points);

        var allAnswers = await _unitOfWork.Repository<QuestionAnswer, Guid>()
            .GetAsync(a => a.QuizSubmissionId == submissionId && !a.IsDeleted, cancellationToken);

        var totalScore = allAnswers.Sum(a => a.Score ?? 0);
        var allGraded = allAnswers.All(a => a.Score.HasValue);

        var gradeItem = await _unitOfWork.Repository<GradeItem, Guid>()
            .GetFirstOrDefaultAsync(gi => gi.QuizId == quizId && !gi.IsDeleted, cancellationToken);

        if (gradeItem is not null)
        {
            var grade = await _unitOfWork.Repository<Grade, Guid>()
                .GetFirstOrDefaultAsync(g => g.GradeItemId == gradeItem.Id && g.StudentUserId == submission.StudentUserId && !g.IsDeleted, cancellationToken);

            if (grade is not null)
            {
                var gradeForUpdate = await _unitOfWork.Repository<Grade, Guid>()
                    .GetByIdForUpdateAsync(grade.Id, cancellationToken);

                if (gradeForUpdate is not null)
                {
                    gradeForUpdate.UpdateScore(totalScore);
                    if (allGraded)
                    {
                        gradeForUpdate.AssignGrade(totalScore, userId);
                    }
                }
            }
        }

        await _unitOfWork.SaveChangesAsync(cancellationToken);

        var userName = await GetUserNameAsync(userId, cancellationToken);
        await _auditLogger.RecordAuditLogAsync(userId, userName, AuditAction.Update, AuditEntityType.Grade,
            answer.Id.ToString(), $"Graded question answer for student '{submission.StudentUserId}' (Score: {request.Score}) in quiz '{quiz.Title}'", cancellationToken: cancellationToken);
    }

    #endregion

    #region Feature 2: AssignSubmissionGrade

    public async Task AssignSubmissionGradeAsync(
        Guid courseId, string type, Guid itemId, Guid submissionId,
        Guid userId, AssignSubmissionGradeRequest request,
        CancellationToken cancellationToken = default)
    {
        var course = await CourseHelper.GetCourseOrThrowAsync(_unitOfWork, courseId, cancellationToken);
        var enrollment = await CourseHelper.GetEnrollmentIfNotCreatorAsync(_enrollmentRepository, course, userId, cancellationToken);
        CourseHelper.EnsureInstructorAccess(course, userId, enrollment);

        Guid studentUserId;
        GradeItem? gradeItem;

        if (type.Equals("assignment", StringComparison.OrdinalIgnoreCase))
        {
            var assignment = await _unitOfWork.Repository<Assignment, Guid>().GetByIdAsync(itemId, cancellationToken);
            if (assignment is null || assignment.CourseId != courseId || assignment.IsDeleted)
                throw NotFoundException.ForEntity<Assignment>(itemId);

            var submission = await _unitOfWork.Repository<AssignmentSubmission, Guid>().GetByIdAsync(submissionId, cancellationToken);
            if (submission is null || submission.AssignmentId != itemId || submission.IsDeleted)
                throw NotFoundException.ForEntity<AssignmentSubmission>(submissionId);

            studentUserId = submission.StudentUserId;
            gradeItem = await _unitOfWork.Repository<GradeItem, Guid>()
                .GetFirstOrDefaultAsync(gi => gi.AssignmentId == itemId && !gi.IsDeleted, cancellationToken);
        }
        else if (type.Equals("quiz", StringComparison.OrdinalIgnoreCase))
        {
            var quiz = await _unitOfWork.Repository<Quiz, Guid>().GetByIdAsync(itemId, cancellationToken);
            if (quiz is null || quiz.CourseId != courseId || quiz.IsDeleted)
                throw NotFoundException.ForEntity<Quiz>(itemId);

            var submission = await _unitOfWork.Repository<QuizSubmission, Guid>().GetByIdAsync(submissionId, cancellationToken);
            if (submission is null || submission.QuizId != itemId || submission.IsDeleted)
                throw NotFoundException.ForEntity<QuizSubmission>(submissionId);

            studentUserId = submission.StudentUserId;
            gradeItem = await _unitOfWork.Repository<GradeItem, Guid>()
                .GetFirstOrDefaultAsync(gi => gi.QuizId == itemId && !gi.IsDeleted, cancellationToken);
        }
        else
        {
            throw new BusinessRuleException("InvalidType", "Type must be 'assignment' or 'quiz'.");
        }

        if (gradeItem is null)
            throw new NotFoundException("GradeItem not found for this item.");

        if (request.Score > gradeItem.TotalPoints)
            throw new BusinessRuleException("ScoreExceedsTotalPoints", $"Score ({request.Score}) cannot exceed total points ({gradeItem.TotalPoints}).");

        var existingGrade = await _unitOfWork.Repository<Grade, Guid>()
            .GetFirstOrDefaultAsync(g => g.GradeItemId == gradeItem.Id && g.StudentUserId == studentUserId && !g.IsDeleted, cancellationToken);

        if (existingGrade is not null)
        {
            var gradeForUpdate = await _unitOfWork.Repository<Grade, Guid>()
                .GetByIdForUpdateAsync(existingGrade.Id, cancellationToken);
            gradeForUpdate?.AssignGrade(request.Score, userId);
        }
        else
        {
            var newGrade = Grade.Create(gradeItem.Id, studentUserId, request.Score, GradingStatus.Graded, userId);
            await _unitOfWork.Repository<Grade, Guid>().AddAsync(newGrade, cancellationToken);
        }

        await _unitOfWork.SaveChangesAsync(cancellationToken);

        var userName = await GetUserNameAsync(userId, cancellationToken);
        await _auditLogger.RecordAuditLogAsync(userId, userName, AuditAction.Update, AuditEntityType.Grade,
            gradeItem.Id.ToString(), $"Assigned grade for {type} '{gradeItem.Name}' to student '{studentUserId}' (Score: {request.Score}/{gradeItem.TotalPoints})", cancellationToken: cancellationToken);
    }

    #endregion

    #region Feature 3: PublishGrades

    public async Task PublishGradesAsync(
        Guid courseId, string type, Guid itemId,
        Guid userId,
        CancellationToken cancellationToken = default)
    {
        var course = await CourseHelper.GetCourseOrThrowAsync(_unitOfWork, courseId, cancellationToken);
        var enrollment = await CourseHelper.GetEnrollmentIfNotCreatorAsync(_enrollmentRepository, course, userId, cancellationToken);
        CourseHelper.EnsureInstructorAccess(course, userId, enrollment);

        GradeItem? gradeItem = type.ToLowerInvariant() switch
        {
            "assignment" => await GetGradeItemWithDeadlineCheckAsync(itemId, courseId, cancellationToken),
            "quiz" => await _unitOfWork.Repository<GradeItem, Guid>()
                .GetFirstOrDefaultAsync(gi => gi.QuizId == itemId && gi.CourseId == courseId && !gi.IsDeleted, cancellationToken),
            "attendance" => await _unitOfWork.Repository<GradeItem, Guid>()
                .GetFirstOrDefaultAsync(gi => gi.AttendanceId == itemId && gi.CourseId == courseId && !gi.IsDeleted, cancellationToken),
            _ => throw new BusinessRuleException("InvalidType", "Type must be 'assignment', 'quiz', or 'attendance'.")
        };

        if (gradeItem is null)
            throw new NotFoundException("GradeItem not found for this item.");

        if (gradeItem.IsPublished)
            throw new BusinessRuleException(
                "AlreadyPublished",
                type.Equals("attendance", StringComparison.OrdinalIgnoreCase)
                    ? "Grades for this attendance topic have already been published."
                    : "Grades for this item have already been published.");

        var gradeItemForUpdate = await _unitOfWork.Repository<GradeItem, Guid>()
            .GetByIdForUpdateAsync(gradeItem.Id, cancellationToken);

        gradeItemForUpdate?.SetPublishedStatus(true);

        await _unitOfWork.SaveChangesAsync(cancellationToken);

        if (gradeItemForUpdate is null) return;
        
        var (notifTitle, notifMessage) = NotificationMessages.GradePublished(gradeItemForUpdate.Name, course.CourseName);
        await _notificationService.CreateNotificationsForAcceptedStudentsAsync(
            courseId,
            NotificationType.GradePublished,
            notifTitle,
            notifMessage,
            gradeItemForUpdate.Id,
            cancellationToken);

        var userName = await GetUserNameAsync(userId, cancellationToken);
        await _auditLogger.RecordAuditLogAsync(userId, userName, AuditAction.Update, AuditEntityType.Grade,
            gradeItem.Id.ToString(), $"Published grades for {type} '{gradeItem.Name}' in course '{course.CourseName}'", cancellationToken: cancellationToken);
    }

    #endregion

    #region Feature 4: GetGradeBook

    public async Task<GradeBookResponse> GetGradeBookAsync(
        Guid courseId, Guid userId,
        CancellationToken cancellationToken = default)
    {
        var course = await CourseHelper.GetCourseOrThrowAsync(_unitOfWork, courseId, cancellationToken);
        var enrollment = await CourseHelper.GetEnrollmentIfNotCreatorAsync(_enrollmentRepository, course, userId, cancellationToken);
        CourseHelper.EnsureEnrolledAccess(course, userId, enrollment);

        var gradeItemProjections = await _gradeRepository.GetGradeItemsForCourseAsync(
            courseId, publishedOnly: true, cancellationToken);

        var gradeItemIds = gradeItemProjections.Select(gi => gi.GradeItemId).ToList();

        var enrollments = await _enrollmentRepository.GetAcceptedEnrollmentsAsync(courseId, cancellationToken);
        var students = enrollments
            .Where(e => e.Role == CourseRole.Student)
            .Select(e => new GradeBookStudentProjection(e.UserId, e.StudentIdInCourse, $"{e.FirstName} {e.LastName}"))
            .ToList();

        var grades = gradeItemIds.Count > 0
            ? await _gradeRepository.GetGradesForCourseAsync(courseId, gradeItemIds, cancellationToken)
            : [];

        var gradesByStudent = grades
            .GroupBy(g => g.StudentUserId)
            .ToDictionary(g => g.Key, g => g.ToDictionary(gr => gr.GradeItemId, gr => gr.Score));

        var totalMaxPoints = gradeItemProjections.Sum(gi => gi.TotalPoints);

        var studentResponses = students.Select(student =>
        {
            var studentGrades = gradesByStudent.TryGetValue(student.StudentUserId, out var sg) ? sg : new Dictionary<Guid, decimal>();

            var totalScore = gradeItemIds.Sum(giId =>
                studentGrades.TryGetValue(giId, out var score) ? score : 0);

            return new GradeBookStudentResponse
            {
                StudentUserId = student.StudentUserId,
                StudentIdInCourse = student.StudentIdInCourse,
                FullName = student.FullName,
                Grades = studentGrades,
                TotalScore = totalScore,
                TotalPercentage = totalMaxPoints > 0 ? Math.Round(totalScore / totalMaxPoints * 100, 2) : 0
            };
        }).ToList();

        return new GradeBookResponse
        {
            GradeItems = gradeItemProjections.Select(gi => new GradeBookGradeItemResponse
            {
                GradeItemId = gi.GradeItemId,
                Name = gi.Name,
                TotalPoints = gi.TotalPoints,
                OrderIndex = gi.OrderIndex,
                Type = gi.Type,
                AssignmentId = gi.AssignmentId,
                QuizId = gi.QuizId,
                AttendanceId = gi.AttendanceId
            }).ToList(),
            Students = studentResponses,
            TotalMaxPoints = totalMaxPoints
        };
    }

    #endregion

    #region Feature 5: AssignGradeByStudent

    public async Task AssignGradeByStudentAsync(
        Guid courseId, Guid gradeItemId, Guid studentUserId,
        Guid userId, AssignGradeByStudentRequest request,
        CancellationToken cancellationToken = default)
    {
        var course = await CourseHelper.GetCourseOrThrowAsync(_unitOfWork, courseId, cancellationToken);
        var enrollment = await CourseHelper.GetEnrollmentIfNotCreatorAsync(_enrollmentRepository, course, userId, cancellationToken);
        CourseHelper.EnsureInstructorAccess(course, userId, enrollment);

        var gradeItem = await _unitOfWork.Repository<GradeItem, Guid>().GetByIdAsync(gradeItemId, cancellationToken);
        if (gradeItem is null || gradeItem.CourseId != courseId || gradeItem.IsDeleted)
            throw NotFoundException.ForEntity<GradeItem>(gradeItemId);

        if (request.Score > gradeItem.TotalPoints)
            throw new BusinessRuleException("ScoreExceedsTotalPoints", $"Score ({request.Score}) cannot exceed total points ({gradeItem.TotalPoints}).");

        var studentEnrollment = await _enrollmentRepository.GetEnrollmentAsync(courseId, studentUserId, cancellationToken);
        if (studentEnrollment is null || studentEnrollment.EnrollmentStatus != EnrollmentStatus.Accepted || studentEnrollment.Role != CourseRole.Student)
            throw new BusinessRuleException("StudentNotEnrolled", "The specified student is not an accepted student in this course.");

        var existingGrade = await _unitOfWork.Repository<Grade, Guid>()
            .GetFirstOrDefaultAsync(g => g.GradeItemId == gradeItemId && g.StudentUserId == studentUserId && !g.IsDeleted, cancellationToken);

        if (existingGrade is not null)
        {
            var gradeForUpdate = await _unitOfWork.Repository<Grade, Guid>()
                .GetByIdForUpdateAsync(existingGrade.Id, cancellationToken);
            gradeForUpdate?.AssignGrade(request.Score, userId);
        }
        else
        {
            var newGrade = Grade.Create(gradeItemId, studentUserId, request.Score, GradingStatus.Graded, userId);
            await _unitOfWork.Repository<Grade, Guid>().AddAsync(newGrade, cancellationToken);
        }

        await _unitOfWork.SaveChangesAsync(cancellationToken);

        if (gradeItem.IsPublished)
        {
            try
            {
                var (notifTitle, notifMessage) = NotificationMessages.GradeUpdated(gradeItem.Name, course.CourseName);
                await _notificationService.CreateNotificationForUserAsync(
                    studentUserId,
                    courseId,
                    NotificationType.GradeUpdated,
                    notifTitle,
                    notifMessage,
                    gradeItem.Id,
                    cancellationToken);
            }
            catch
            {
                // Grade update persistence succeeded; notification dispatch is non-blocking.
            }
        }

        var userName = await GetUserNameAsync(userId, cancellationToken);
        await _auditLogger.RecordAuditLogAsync(userId, userName, AuditAction.Update, AuditEntityType.Grade,
            gradeItem.Id.ToString(), $"Assigned score of {request.Score} to student '{studentUserId}' for grade item '{gradeItem.Name}' in course '{course.CourseName}'", cancellationToken: cancellationToken);
    }

    #endregion

    #region Feature 6: ReorderGradeItems

    public async Task ReorderGradeItemsAsync(
        Guid courseId, Guid userId, ReorderGradeItemsRequest request,
        CancellationToken cancellationToken = default)
    {
        var course = await CourseHelper.GetCourseOrThrowAsync(_unitOfWork, courseId, cancellationToken);
        var enrollment = await CourseHelper.GetEnrollmentIfNotCreatorAsync(_enrollmentRepository, course, userId, cancellationToken);
        CourseHelper.EnsureInstructorAccess(course, userId, enrollment);

        var gradeItemIds = request.Items.Select(i => i.GradeItemId).ToList();

        if (gradeItemIds.Distinct().Count() != gradeItemIds.Count)
            throw new BusinessRuleException("DuplicateGradeItemIds", "Duplicate GradeItem IDs are not allowed in the reorder request.");

        var gradeItems = await _unitOfWork.Repository<GradeItem, Guid>()
            .GetAsync(gi => gi.CourseId == courseId && !gi.IsDeleted, cancellationToken);

        var gradeItemMap = gradeItems.ToDictionary(gi => gi.Id);

        foreach (var item in request.Items)
        {
            if (!gradeItemMap.ContainsKey(item.GradeItemId))
                throw new BusinessRuleException("GradeItemNotInCourse", $"GradeItem {item.GradeItemId} does not belong to this course.");

            var gradeItemForUpdate = await _unitOfWork.Repository<GradeItem, Guid>()
                .GetByIdForUpdateAsync(item.GradeItemId, cancellationToken);
            gradeItemForUpdate?.SetOrderIndex(item.OrderIndex);
        }

        await _unitOfWork.SaveChangesAsync(cancellationToken);

        var userName = await GetUserNameAsync(userId, cancellationToken);
        await _auditLogger.RecordAuditLogAsync(userId, userName, AuditAction.Update, AuditEntityType.Grade,
            courseId.ToString(), $"Reordered grade items in course '{course.CourseName}'", cancellationToken: cancellationToken);
    }

    #endregion

    #region Feature 7: UpdateGradeItemTotalPoints

    public async Task UpdateGradeItemTotalPointsAsync(
        Guid courseId, Guid gradeItemId,
        Guid userId, UpdateGradeItemTotalPointsRequest request,
        CancellationToken cancellationToken = default)
    {
        var course = await CourseHelper.GetCourseOrThrowAsync(_unitOfWork, courseId, cancellationToken);
        var enrollment = await CourseHelper.GetEnrollmentIfNotCreatorAsync(_enrollmentRepository, course, userId, cancellationToken);
        CourseHelper.EnsureInstructorAccess(course, userId, enrollment);

        var gradeItem = await _unitOfWork.Repository<GradeItem, Guid>().GetByIdAsync(gradeItemId, cancellationToken);
        if (gradeItem is null || gradeItem.CourseId != courseId || gradeItem.IsDeleted)
            throw NotFoundException.ForEntity<GradeItem>(gradeItemId);

        var oldTotalPoints = gradeItem.TotalPoints;
        var newTotalPoints = request.TotalPoints;

        if (oldTotalPoints > 0 && oldTotalPoints != newTotalPoints)
        {
            var grades = await _unitOfWork.Repository<Grade, Guid>()
                .GetAsync(g => g.GradeItemId == gradeItemId && !g.IsDeleted, cancellationToken);

            foreach (var grade in grades)
            {
                var gradeForUpdate = await _unitOfWork.Repository<Grade, Guid>()
                    .GetByIdForUpdateAsync(grade.Id, cancellationToken);

                if (gradeForUpdate is not null)
                {
                    var newScore = Math.Round(gradeForUpdate.Score * (newTotalPoints / oldTotalPoints), 2);
                    gradeForUpdate.UpdateScore(newScore);
                }
            }
        }

        var gradeItemForUpdate = await _unitOfWork.Repository<GradeItem, Guid>()
            .GetByIdForUpdateAsync(gradeItemId, cancellationToken);
        gradeItemForUpdate?.UpdateTotalPoints(newTotalPoints);

        await _unitOfWork.SaveChangesAsync(cancellationToken);

        var userName = await GetUserNameAsync(userId, cancellationToken);
        await _auditLogger.RecordAuditLogAsync(userId, userName, AuditAction.Update, AuditEntityType.Grade,
            gradeItemId.ToString(), $"Updated total points for grade item '{gradeItem.Name}' from {oldTotalPoints} to {newTotalPoints} in course '{course.CourseName}'", cancellationToken: cancellationToken);
    }

    #endregion

    #region Feature 8: AddExternalGrades

    public async Task AddExternalGradesAsync(
        Guid courseId, Guid userId, Stream excelStream,
        CancellationToken cancellationToken = default)
    {
        var course = await CourseHelper.GetCourseOrThrowAsync(_unitOfWork, courseId, cancellationToken);
        var enrollment = await CourseHelper.GetEnrollmentIfNotCreatorAsync(_enrollmentRepository, course, userId, cancellationToken);
        CourseHelper.EnsureInstructorAccess(course, userId, enrollment);

        using var workbook = new XLWorkbook(excelStream);
        var worksheet = workbook.Worksheet(1);

        var lastRow = worksheet.LastRowUsed()?.RowNumber() ?? 0;
        var lastCol = worksheet.LastColumnUsed()?.ColumnNumber() ?? 0;

        if (lastRow < 2 || lastCol < 2)
            throw new BusinessRuleException("InvalidExcelFormat", "The Excel file must have a header row, at least one data row, and at least two columns (StudentId + one grade column).");

        var enrollments = await _enrollmentRepository.GetAcceptedEnrollmentsAsync(courseId, cancellationToken);
        var studentMap = enrollments
            .Where(e => e.Role == CourseRole.Student && e.StudentIdInCourse is not null)
            .ToDictionary(e => e.StudentIdInCourse!, e => e.UserId);

        var maxOrderIndex = await _gradeRepository.GetMaxOrderIndexAsync(courseId, cancellationToken);
        var createdGradeItems = new List<GradeItem>();

        for (int col = 2; col <= lastCol; col++)
        {
            var columnHeader = worksheet.Cell(1, col).GetString().Trim();
            if (string.IsNullOrWhiteSpace(columnHeader))
                continue;

            var scores = new List<(Guid StudentUserId, decimal Score)>();
            decimal maxScore = 0;

            for (int row = 2; row <= lastRow; row++)
            {
                var studentIdCell = worksheet.Cell(row, 1).GetString().Trim();
                var scoreCell = worksheet.Cell(row, col);

                if (string.IsNullOrWhiteSpace(studentIdCell))
                    continue;

                if (!studentMap.TryGetValue(studentIdCell, out var studentUserId))
                    throw new BusinessRuleException("StudentNotFound", $"Student with ID '{studentIdCell}' (row {row}) was not found in the course.");

                if (!scoreCell.TryGetValue<decimal>(out var score))
                    throw new BusinessRuleException("InvalidScore", $"Invalid score value at row {row}, column {col} ('{columnHeader}').");

                if (score < 0)
                    throw new BusinessRuleException("NegativeScore", $"Score at row {row}, column {col} cannot be negative.");

                scores.Add((studentUserId, score));
                if (score > maxScore) maxScore = score;
            }

            if (scores.Count == 0)
                continue;

            maxOrderIndex++;
            var totalPoints = maxScore > 0 ? maxScore : 100;

            var gradeItem = GradeItem.Create(
                courseId,
                columnHeader,
                totalPoints,
                GradeItemType.External,
                true, 
                maxOrderIndex);

            await _unitOfWork.Repository<GradeItem, Guid>().AddAsync(gradeItem, cancellationToken);
            createdGradeItems.Add(gradeItem);

            foreach (var (studentUserId, score) in scores)
            {
                var grade = Grade.Create(gradeItem.Id, studentUserId, score, GradingStatus.Graded, userId);
                await _unitOfWork.Repository<Grade, Guid>().AddAsync(grade, cancellationToken);
            }
        }

        await _unitOfWork.SaveChangesAsync(cancellationToken);

        foreach (var gradeItem in createdGradeItems)
        {
            var (notifTitle, notifMessage) = NotificationMessages.ExternalGradeAdded(gradeItem.Name, course.CourseName);
            await _notificationService.CreateNotificationsForAcceptedStudentsAsync(
                courseId,
                NotificationType.ExternalGradeAdded,
                notifTitle,
                notifMessage,
                gradeItem.Id,
                cancellationToken);
        }

        var userName = await GetUserNameAsync(userId, cancellationToken);
        await _auditLogger.RecordAuditLogAsync(userId, userName, AuditAction.BulkAction, AuditEntityType.Grade,
            courseId.ToString(), $"Imported external grades from Excel for course '{course.CourseName}'", cancellationToken: cancellationToken);
    }

    #endregion

    #region Feature 9: DownloadGradeBook

    public async Task<byte[]> DownloadGradeBookAsync(
        Guid courseId, Guid userId,
        CancellationToken cancellationToken = default)
    {
        var course = await CourseHelper.GetCourseOrThrowAsync(_unitOfWork, courseId, cancellationToken);
        var enrollment = await CourseHelper.GetEnrollmentIfNotCreatorAsync(_enrollmentRepository, course, userId, cancellationToken);
        CourseHelper.EnsureInstructorAccess(course, userId, enrollment);

        var gradeItemProjections = await _gradeRepository.GetGradeItemsForCourseAsync(courseId, cancellationToken: cancellationToken);
        var gradeItemIds = gradeItemProjections.Select(gi => gi.GradeItemId).ToList();

        var enrollments = await _enrollmentRepository.GetAcceptedEnrollmentsAsync(courseId, cancellationToken);
        var students = enrollments
            .Where(e => e.Role == CourseRole.Student)
            .OrderBy(e => e.StudentIdInCourse)
            .ThenBy(e => e.FirstName)
            .ToList();

        var grades = gradeItemIds.Count > 0
            ? await _gradeRepository.GetGradesForCourseAsync(courseId, gradeItemIds, cancellationToken)
            : [];

        var gradesByStudent = grades
            .GroupBy(g => g.StudentUserId)
            .ToDictionary(g => g.Key, g => g.ToDictionary(gr => gr.GradeItemId, gr => gr.Score));

        var totalMaxPoints = gradeItemProjections.Sum(gi => gi.TotalPoints);

        using var workbook = new XLWorkbook();
        var worksheet = workbook.Worksheets.Add("GradeBook");

        worksheet.Cell(1, 1).Value = "Student ID";
        worksheet.Cell(1, 2).Value = "Student Name";

        for (int i = 0; i < gradeItemProjections.Count; i++)
        {
            var gi = gradeItemProjections[i];
            worksheet.Cell(1, i + 3).Value = $"{gi.Name} ({gi.TotalPoints})";
        }

        worksheet.Cell(1, gradeItemProjections.Count + 3).Value = "Total";
        worksheet.Cell(1, gradeItemProjections.Count + 4).Value = "Percentage";

        var headerRange = worksheet.Range(1, 1, 1, gradeItemProjections.Count + 4);
        headerRange.Style.Font.Bold = true;
        headerRange.Style.Fill.BackgroundColor = XLColor.LightGray;

        for (int row = 0; row < students.Count; row++)
        {
            var student = students[row];
            var excelRow = row + 2;

            worksheet.Cell(excelRow, 1).Value = student.StudentIdInCourse ?? "";
            worksheet.Cell(excelRow, 2).Value = $"{student.FirstName} {student.LastName}";

            var studentGrades = gradesByStudent.TryGetValue(student.UserId, out var sg) ? sg : new Dictionary<Guid, decimal>();

            decimal totalScore = 0;
            for (int i = 0; i < gradeItemProjections.Count; i++)
            {
                var giId = gradeItemProjections[i].GradeItemId;
                var score = studentGrades.TryGetValue(giId, out var s) ? s : 0;
                worksheet.Cell(excelRow, i + 3).Value = score;
                totalScore += score;
            }

            worksheet.Cell(excelRow, gradeItemProjections.Count + 3).Value = totalScore;
            worksheet.Cell(excelRow, gradeItemProjections.Count + 4).Value = totalMaxPoints > 0
                ? Math.Round(totalScore / totalMaxPoints * 100, 2)
                : 0;
        }

        worksheet.Columns().AdjustToContents();

        using var memoryStream = new MemoryStream();
        workbook.SaveAs(memoryStream);
        return memoryStream.ToArray();
    }

    #endregion

    #region Private Helpers

    private async Task<GradeItem?> GetGradeItemWithDeadlineCheckAsync(
        Guid assignmentId, Guid courseId, CancellationToken cancellationToken)
    {
        var assignment = await _unitOfWork.Repository<Assignment, Guid>().GetByIdAsync(assignmentId, cancellationToken);
        if (assignment is null || assignment.CourseId != courseId || assignment.IsDeleted)
            return null;

        if (DateTime.UtcNow < assignment.DueDate)
            throw new BusinessRuleException("DeadlineNotPassed", "Cannot publish assignment grades before the deadline has passed.");

        return await _unitOfWork.Repository<GradeItem, Guid>()
            .GetFirstOrDefaultAsync(gi => gi.AssignmentId == assignmentId && gi.CourseId == courseId && !gi.IsDeleted, cancellationToken);
    }

    #endregion
}
