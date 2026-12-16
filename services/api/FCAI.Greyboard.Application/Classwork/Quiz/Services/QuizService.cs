using FCAI.Greyboard.Application.Abstraction.SharedKernel.Services;
using Greyboard.Application.Abstractions.Admin.Services;
using Greyboard.Application.Abstractions.Calendar.Services;
using Greyboard.Application.Abstractions.CourseManagement.DTOs;
using Greyboard.Application.Abstractions.CourseManagement.Services;
using Greyboard.Application.Abstractions.Notifications.Services;
using INotificationService = Greyboard.Application.Abstractions.Notifications.Services.INotificationService;
using NotificationType = Greyboard.Domain.Entities.Notifications.Enums.NotificationType;
using Greyboard.Application.Abstractions.SharedKernel.Constants;
using Greyboard.Application.CourseManagement.Helpers;
using Greyboard.Application.SharedKernel.Exceptions;
using Greyboard.Domain.Entities.CourseManagement.Enums;
using Greyboard.Domain.Entities.Admin.Enums;
using Greyboard.Domain.Entities.Notifications;
using Greyboard.Domain.Entities.Notifications.Enums;
using Microsoft.Extensions.Logging;
using FCAI.Greyboard.Domain.Entities.Classwork.Grade;
using FCAI.Greyboard.Domain.Entities.Classwork.Quiz;
using FCAI.Greyboard.Domain.Entities.Classwork.Grade.Enums;
using FCAI.Greyboard.Domain.Entities.Classwork.Quiz.Enums;
using FCAI.Greyboard.Domain.Repositories;

namespace Greyboard.Application.CourseManagement.Services;

public class QuizService : IQuizService
{
    private readonly IUnitOfWork _unitOfWork;
    private readonly ICourseEnrollmentRepository _enrollmentRepository;
    private readonly IQuizRepository _quizRepository;
    private readonly IFileStorageService _fileStorageService;
    private readonly ICheatingDetectionPublisher _cheatingPublisher;
    private readonly Greyboard.Application.Abstractions.UserManagement.Services.IIdentityService _identityService;
    private readonly ICourseCalendarService _calendarService;
    private readonly IAuditLogger _auditLogger;
    private readonly INotificationService _notificationService;
    private readonly ILogger<QuizService> _logger;
    private readonly IGradeRepository _gradeRepository;

    public QuizService(
        IUnitOfWork unitOfWork,
        ICourseEnrollmentRepository enrollmentRepository,
        IQuizRepository quizRepository,
        IFileStorageService fileStorageService,
        ICheatingDetectionPublisher cheatingPublisher,
        Greyboard.Application.Abstractions.UserManagement.Services.IIdentityService identityService,
        IAuditLogger auditLogger,
        ILogger<QuizService> logger,
        IGradeRepository gradeRepository,
        ICourseCalendarService calendarService,
        INotificationService notificationService)
    {
        _unitOfWork = unitOfWork;
        _enrollmentRepository = enrollmentRepository;
        _quizRepository = quizRepository;
        _fileStorageService = fileStorageService;
        _cheatingPublisher = cheatingPublisher;
        _identityService = identityService;
        _auditLogger = auditLogger;
        _calendarService = calendarService;
        _notificationService = notificationService;
        _logger = logger;
        _gradeRepository = gradeRepository;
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

    public async Task CreateQuizAsync(Guid courseId, Guid userId, CreateOrUpdateQuizRequest request, Dictionary<int, FileUploadRequest>? attachments, CancellationToken cancellationToken = default)
    {
        await _unitOfWork.ExecuteInTransactionAsync(async ct =>
        {
            var course = await CourseHelper.GetCourseOrThrowAsync(_unitOfWork, courseId, ct);
            var enrollment = await CourseHelper.GetEnrollmentIfNotCreatorAsync(_enrollmentRepository, course, userId, ct);
            CourseHelper.EnsureCreatorOrInstructorAccess(course, userId, enrollment);

            var quiz = Quiz.Create(
                courseId,
                userId,
                request.Title,
                request.StartDateTime,
                request.DurationMinutes,
                request.QuizType,
                request.Description,
                request.RandomizeQuestions,
                request.ShowCorrectAnswers,
                request.EnableAutoGradingForWrittenQuestions,
                request.EnableCheatDetection);

            quiz.SetNumberOfQuestions(request.Questions.Count);

            CreateQuestionsAndOptions(quiz.Id, request.Questions);

            await _unitOfWork.Repository<Quiz, Guid>().AddAsync(quiz, ct);

            foreach (var questionDto in request.Questions)
            {
                if (attachments != null && attachments.TryGetValue(questionDto.OrderIndex, out var attachment))
                {
                    var fileExtension = Path.GetExtension(attachment.FileName);
                    var newFileName = $"{Guid.NewGuid()}{fileExtension}";
                    var containerName = $"courses/{courseId}/quizzes/{quiz.Id}/questions";
                    
                    var fileOptions = new FileStorageOptions { ContentType = attachment.ContentType };
                    var result = await _fileStorageService.SaveFileAsync(
                        attachment.Content, 
                        newFileName, 
                        containerName, 
                        fileOptions, 
                        ct);
                        
                    if (result.Success)
                    {
                        questionDto.AttachmentPath = result.Url ?? result.FilePath;
                    }
                }

                var question = BuildQuestion(quiz.Id, questionDto);
                await _unitOfWork.Repository<QuizQuestion, Guid>().AddAsync(question, ct);

                foreach (var optionDto in questionDto.Options)
                {
                    var option = QuestionOption.Create(question.Id, optionDto.OrderIndex, optionDto.OptionText, optionDto.IsCorrect);
                    await _unitOfWork.Repository<QuestionOption, Guid>().AddAsync(option, ct);
                }
            }

            var maxOrderIndex = await _gradeRepository.GetMaxOrderIndexAsync(courseId, ct);

            var gradeItem = GradeItem.Create(
                courseId,
                request.Title,
                request.TotalPoints,
                GradeItemType.Quiz,
                false,
                maxOrderIndex + 1,
                quizId: quiz.Id);
            
            await _unitOfWork.Repository<GradeItem, Guid>().AddAsync(gradeItem, ct);

            await _unitOfWork.SaveChangesAsync(ct);

            var userName = await GetUserNameAsync(userId, ct);
            await _auditLogger.RecordAuditLogAsync(userId, userName, AuditAction.Create, AuditEntityType.Quiz,
                quiz.Id.ToString(), $"Created quiz '{quiz.Title}' in course '{course.CourseName}'", cancellationToken: ct);

            await _calendarService.SyncQuizEventAsync(
                courseId,
                userId,
                quiz.Id,
                quiz.Title,
                quiz.StartDateTime,
                quiz.DurationMinutes,
                ct);

            var (notifTitle, notifMessage) = NotificationMessages.NewQuiz(quiz.Title, course.CourseName);
            await _notificationService.CreateNotificationsForAcceptedStudentsAsync(
                courseId,
                NotificationType.NewQuiz,
                notifTitle,
                notifMessage,
                quiz.Id,
                ct);
        }, cancellationToken);
    }

    public async Task UpdateQuizAsync(Guid courseId, Guid userId, CreateOrUpdateQuizRequest request, Dictionary<int, FileUploadRequest>? attachments, CancellationToken cancellationToken = default)
    {
        if (request.QuizId is null || request.QuizId == Guid.Empty)
            throw new BusinessRuleException("QuizIdRequired", "Quiz ID is required for update.");

        await _unitOfWork.ExecuteInTransactionAsync(async ct =>
        {
            var course = await CourseHelper.GetCourseOrThrowAsync(_unitOfWork, courseId, ct);
            var enrollment = await CourseHelper.GetEnrollmentIfNotCreatorAsync(_enrollmentRepository, course, userId, ct);
            CourseHelper.EnsureCreatorOrInstructorAccess(course, userId, enrollment);

            var quiz = await _quizRepository.GetQuizWithQuestionsAndOptionsForUpdateAsync(request.QuizId.Value, ct);
            ValidateQuizExists(quiz, request.QuizId.Value);
            ValidateQuizBelongsToCourse(quiz!, courseId);

            var gradeItem = await _unitOfWork.Repository<GradeItem, Guid>()
                .GetFirstOrDefaultAsync(g => g.QuizId == quiz!.Id && !g.IsDeleted, ct);
            if (gradeItem is { IsPublished: true })
                throw new BusinessRuleException("QuizAlreadyPublished", "Cannot modify a quiz whose grades have already been published.");

            var hasSubmissions = await _unitOfWork.Repository<QuizSubmission, Guid>()
                .ExistsAsync(s => s.QuizId == quiz!.Id && !s.IsDeleted, ct);

            if (hasSubmissions)
            {
                ValidateNoStructuralChangesWithSubmissions(quiz!, request, gradeItem, attachments);

                quiz!.UpdateDetails(
                    request.Title,
                    request.Description,
                    request.StartDateTime,
                    request.DurationMinutes,
                    request.QuizType,
                    request.RandomizeQuestions,
                    request.ShowCorrectAnswers,
                    request.EnableAutoGradingForWrittenQuestions,
                    quiz.EnableCheatDetection);

                quiz.RecalculateStatus(DateTime.UtcNow);

                if (gradeItem is not null)
                {
                    var gradeItemForUpdate = await _unitOfWork.Repository<GradeItem, Guid>()
                        .GetByIdForUpdateAsync(gradeItem.Id, ct);
                    gradeItemForUpdate?.UpdateDetails(request.Title, gradeItem.TotalPoints);
                }
            }
            else
            {
                var newEndDateTime = request.StartDateTime.AddMinutes(request.DurationMinutes);
                ValidateCheatDetectionChange(quiz!, request.EnableCheatDetection, newEndDateTime);

                HardDeleteExistingQuestionsAndOptions(quiz!);

                quiz!.UpdateDetails(
                    request.Title,
                    request.Description,
                    request.StartDateTime,
                    request.DurationMinutes,
                    request.QuizType,
                    request.RandomizeQuestions,
                    request.ShowCorrectAnswers,
                    request.EnableAutoGradingForWrittenQuestions,
                    request.EnableCheatDetection);

                quiz.RecalculateStatus(DateTime.UtcNow);
                quiz.SetNumberOfQuestions(request.Questions.Count);

                foreach (var questionDto in request.Questions)
                {
                    if (attachments != null && attachments.TryGetValue(questionDto.OrderIndex, out var attachment))
                    {
                        var fileExtension = Path.GetExtension(attachment.FileName);
                        var newFileName = $"{Guid.NewGuid()}{fileExtension}";
                        var containerName = $"courses/{courseId}/quizzes/{quiz.Id}/questions";
                        
                        var fileOptions = new FileStorageOptions { ContentType = attachment.ContentType };
                        var result = await _fileStorageService.SaveFileAsync(
                            attachment.Content, 
                            newFileName, 
                            containerName, 
                            fileOptions, 
                            ct);
                            
                        if (result.Success)
                        {
                            questionDto.AttachmentPath = result.Url ?? result.FilePath;
                        }
                    }

                    var question = BuildQuestion(quiz.Id, questionDto);
                    await _unitOfWork.Repository<QuizQuestion, Guid>().AddAsync(question, ct);

                    foreach (var optionDto in questionDto.Options)
                    {
                        var option = QuestionOption.Create(question.Id, optionDto.OrderIndex, optionDto.OptionText, optionDto.IsCorrect);
                        await _unitOfWork.Repository<QuestionOption, Guid>().AddAsync(option, ct);
                    }
                }

                if (gradeItem is not null)
                {
                    var gradeItemForUpdate = await _unitOfWork.Repository<GradeItem, Guid>()
                        .GetByIdForUpdateAsync(gradeItem.Id, ct);
                    gradeItemForUpdate?.UpdateDetails(request.Title, request.TotalPoints);
                }
            }

            await _unitOfWork.SaveChangesAsync(ct);

            var userName = await GetUserNameAsync(userId, ct);
            await _auditLogger.RecordAuditLogAsync(userId, userName, AuditAction.Update, AuditEntityType.Quiz,
                quiz!.Id.ToString(), $"Updated quiz '{quiz.Title}' in course '{course.CourseName}'", cancellationToken: ct);

            await _calendarService.SyncQuizEventAsync(
                courseId,
                userId,
                quiz!.Id,
                quiz.Title,
                quiz.StartDateTime,
                quiz.DurationMinutes,
                ct);
        }, cancellationToken);
    }

    public async Task RemoveQuizAsync(Guid courseId, Guid userId, Guid quizId, CancellationToken cancellationToken = default)
    {
        var course = await CourseHelper.GetCourseOrThrowAsync(_unitOfWork, courseId, cancellationToken);
        var enrollment = await CourseHelper.GetEnrollmentIfNotCreatorAsync(_enrollmentRepository, course, userId, cancellationToken);
        CourseHelper.EnsureCreatorOrInstructorAccess(course, userId, enrollment);

        var quiz = await _unitOfWork.Repository<Quiz, Guid>().GetByIdForUpdateAsync(quizId, cancellationToken);
        ValidateQuizExists(quiz, quizId);
        ValidateQuizBelongsToCourse(quiz!, courseId);

        quiz!.MarkAsDeleted(userId.ToString());
        
        var gradeItem = await _unitOfWork.Repository<GradeItem, Guid>()
            .GetFirstOrDefaultAsync(g => g.QuizId == quizId, cancellationToken);
        if (gradeItem is not null)
        {
            var gradeItemForUpdate = await _unitOfWork.Repository<GradeItem, Guid>()
                .GetByIdForUpdateAsync(gradeItem.Id, cancellationToken);
            gradeItemForUpdate?.MarkAsDeleted(userId.ToString());
        }

        await _unitOfWork.SaveChangesAsync(cancellationToken);

        var userName = await GetUserNameAsync(userId, cancellationToken);
        await _auditLogger.RecordAuditLogAsync(userId, userName, AuditAction.Delete, AuditEntityType.Quiz,
            quizId.ToString(), $"Deleted quiz '{quiz!.Title}' in course '{course.CourseName}'", cancellationToken: cancellationToken);

        await _calendarService.RemoveLinkedEventAsync(
            courseId,
            quizId,
            cancellationToken);
    }

    public async Task<List<QuizListItemResponse>> GetQuizzesAsync(Guid courseId, Guid userId, CancellationToken cancellationToken = default)
    {
        var course = await CourseHelper.GetCourseOrThrowAsync(_unitOfWork, courseId, cancellationToken);
        var enrollment = await CourseHelper.GetEnrollmentIfNotCreatorAsync(_enrollmentRepository, course, userId, cancellationToken);

        var quizzes = await _quizRepository.GetQuizzesByCourseIdAsync(courseId, cancellationToken);
        var orderedQuizzes = quizzes.OrderByDescending(q => q.CreatedOn).ToList();

        bool isStudent = IsStudentAccess(course.CreatorId, userId, enrollment);

        if (isStudent)
        {
            var submissionStatuses = await _quizRepository.GetQuizSubmissionStatusesAsync(courseId, userId, cancellationToken);
            var submissionMap = submissionStatuses.ToDictionary(s => s.QuizId, s => s.HasSubmission);
            return BuildStudentQuizList(orderedQuizzes, submissionMap);
        }

        return BuildInstructorQuizList(orderedQuizzes);
    }

    public async Task<QuizDetailResponse> GetQuizByIdAsync(Guid courseId, Guid userId, Guid quizId, CancellationToken cancellationToken = default)
    {
        var course = await CourseHelper.GetCourseOrThrowAsync(_unitOfWork, courseId, cancellationToken);
        var enrollment = await CourseHelper.GetEnrollmentIfNotCreatorAsync(_enrollmentRepository, course, userId, cancellationToken);

        var quiz = await _quizRepository.GetQuizWithQuestionsAndOptionsAsync(quizId, cancellationToken);
        ValidateQuizExists(quiz, quizId);
        ValidateQuizBelongsToCourse(quiz!, courseId);

        bool isStudent = IsStudentAccess(course.CreatorId, userId, enrollment);

        if (isStudent)
        {
            EnsureStudentCanAccessQuiz(enrollment!, quiz!);
            return BuildQuizDetailResponse(quiz!, isStudent, userId);
        }

        CourseHelper.EnsureCreatorOrInstructorAccess(course, userId, enrollment);
        return BuildQuizDetailResponse(quiz!, isStudent, userId);
    }

    public async Task SubmitQuizAsync(Guid courseId, Guid userId, Guid quizId, SubmitQuizRequest request, FileUploadRequest? video, CancellationToken cancellationToken = default)
    {
        await _unitOfWork.ExecuteInTransactionAsync(async ct =>
        {
            var course = await CourseHelper.GetCourseOrThrowAsync(_unitOfWork, courseId, ct);
            var enrollment = await CourseHelper.GetEnrollmentIfNotCreatorAsync(_enrollmentRepository, course, userId, ct);
            
            if (enrollment is null || enrollment.EnrollmentStatus != EnrollmentStatus.Accepted || enrollment.IsDeleted)
                throw new ForbiddenException("You must be an accepted member of this course to submit this quiz.");
            
            var quiz = await _quizRepository.GetQuizWithQuestionsAndOptionsAsync(quizId, ct);
            ValidateQuizExists(quiz, quizId);
            ValidateQuizBelongsToCourse(quiz!, courseId);

            if (quiz!.Status != QuizStatus.Launched && DateTime.UtcNow > quiz.DeadlineWithGrace)
                throw new BusinessRuleException("QuizEnded", "You cannot submit this quiz because it has ended.");
            if (quiz.Status == QuizStatus.Pending)
                throw new BusinessRuleException("QuizNotLaunched", "You cannot submit this quiz yet.");

            var hasSubmitted = await _quizRepository.HasStudentSubmittedAsync(quizId, userId, ct);
            if (hasSubmitted)
                throw new BusinessRuleException("AlreadySubmitted", "You have already submitted this quiz.");

            var submission = QuizSubmission.Create(quizId, userId);
            
            if (video is not null)
            {
                var fileExtension = Path.GetExtension(video.FileName);
                var newFileName = $"{Guid.NewGuid()}{fileExtension}";
                var containerName = $"courses/{courseId}/quizzes/{quiz.Id}/submissions/{submission.Id}";
                var fileOptions = new FileStorageOptions { ContentType = video.ContentType };
                
                var result = await _fileStorageService.SaveFileAsync(video.Content, newFileName, containerName, fileOptions, ct);
                if (result.Success)
                    submission.AttachVideo(result.Url ?? result.FilePath!, result.Size, TimeSpan.Zero);
            }

            decimal totalScore = 0;
            bool needsManualGrading = false;
            var answersToAdd = new List<QuestionAnswer>();

            foreach (var answerDto in request.Answers)
            {
                var question = quiz.Questions.FirstOrDefault(q => q.Id == answerDto.QuizQuestionId);
                if (question is null) continue;

                decimal? answerScore = null;
                bool? isCorrect = null;

                if (question.QuestionType == QuestionType.MCQ)
                {
                    isCorrect = answerDto.ChosenOptionIndex == question.CorrectOptionIndex;
                    answerScore = isCorrect.Value ? question.Points : 0;
                    totalScore += answerScore.Value;
                }
                else
                {
                    needsManualGrading = true;
                }

                var answer = QuestionAnswer.Create(submission.Id, question.Id, answerDto.ChosenOptionIndex, answerDto.TextAnswer);
                if (answerScore.HasValue && isCorrect.HasValue)
                {
                    answer.GradeAnswer(answerScore.Value, isCorrect.Value);
                }
                answersToAdd.Add(answer);
            }

            var gradingStatus = needsManualGrading ? GradingStatus.Pending : GradingStatus.Graded;

            submission.Submit();

            await _unitOfWork.Repository<QuizSubmission, Guid>().AddAsync(submission, ct);
            await _unitOfWork.Repository<QuestionAnswer, Guid>().AddRangeAsync(answersToAdd, ct);

            var gradeItem = await _unitOfWork.Repository<GradeItem, Guid>()
                .GetFirstOrDefaultAsync(gi => gi.QuizId == quizId, ct);

            if (gradeItem is not null)
            {
                var grade = Grade.Create(gradeItem.Id, userId, totalScore, gradingStatus);
                await _unitOfWork.Repository<Grade, Guid>().AddAsync(grade, ct);
            }

            if (quiz.EnableCheatDetection && submission.VideoPath is not null)
            {
                var userProfile = await _identityService.GetUserProfileAsync(userId, ct);
                await _cheatingPublisher.PublishAsync(new CheatingDetectionPublishDto
                {
                    QuizSubmissionId = submission.Id,
                    QuizId = quizId,
                    StudentUserId = userId,
                    UserFullName = userProfile.FirstName + " " + userProfile.LastName,
                    StudentIdInCourse = enrollment.StudentIdInCourse,
                    VideoPath = submission.VideoPath,
                    VideoSize = submission.VideoSize ?? 0,
                    VideoDuration = submission.VideoDuration ?? TimeSpan.Zero,
                    SubmittedAt = submission.SubmissionDateTime
                }, ct);
            }

            await _unitOfWork.SaveChangesAsync(ct);

            var userName = await GetUserNameAsync(userId, ct);
            await _auditLogger.RecordAuditLogAsync(userId, userName, AuditAction.Create, AuditEntityType.Quiz,
                submission.Id.ToString(), $"Submitted quiz '{quiz!.Title}' in course '{course.CourseName}'", cancellationToken: ct);
        }, cancellationToken);
    }

    public async Task<QuizSubmissionListResponse> GetSubmissionsAsync(Guid courseId, Guid userId, Guid quizId, CancellationToken cancellationToken = default)
    {
        var course = await CourseHelper.GetCourseOrThrowAsync(_unitOfWork, courseId, cancellationToken);
        var enrollment = await CourseHelper.GetEnrollmentIfNotCreatorAsync(_enrollmentRepository, course, userId, cancellationToken);
        CourseHelper.EnsureCreatorOrInstructorAccess(course, userId, enrollment);

        var submissions = await _quizRepository.GetSubmissionsByQuizIdAsync(quizId, cancellationToken);

        return new QuizSubmissionListResponse
        {
            Submissions = submissions.Select(s => new QuizSubmissionItemResponse
            {
                SubmissionId = s.SubmissionId,
                StudentFullName = s.StudentFullName,
                StudentIdInCourse = s.StudentIdInCourse,
                SubmissionDateTime = s.SubmissionDateTime,
                GradingStatus = s.GradingStatus
            }).ToList(),
            TotalCount = submissions.Count
        };
    }

    public async Task<QuizSubmissionDetailResponse> GetSubmissionByIdAsync(Guid courseId, Guid userId, Guid quizId, Guid submissionId, CancellationToken cancellationToken = default)
    {
        var course = await CourseHelper.GetCourseOrThrowAsync(_unitOfWork, courseId, cancellationToken);
        var enrollment = await CourseHelper.GetEnrollmentIfNotCreatorAsync(_enrollmentRepository, course, userId, cancellationToken);
        CourseHelper.EnsureCreatorOrInstructorAccess(course, userId, enrollment);

        var quiz = await _unitOfWork.Repository<Quiz, Guid>().GetByIdAsync(quizId, cancellationToken);
        ValidateQuizExists(quiz, quizId);

        var submission = await _quizRepository.GetSubmissionDetailAsync(submissionId, cancellationToken);
        if (submission is null)
            throw NotFoundException.ForEntity<QuizSubmission>(submissionId);

        var gradeItem = await _unitOfWork.Repository<GradeItem, Guid>()
            .GetFirstOrDefaultAsync(gi => gi.QuizId == quizId && !gi.IsDeleted, cancellationToken);

        return new QuizSubmissionDetailResponse
        {
            SubmissionId = submission.SubmissionId,
            StudentFullName = submission.StudentFullName,
            StudentIdInCourse = submission.StudentIdInCourse,
            SubmissionDateTime = submission.SubmissionDateTime,
            TotalScore = submission.TotalScore,
            QuizTotalPoints = gradeItem?.TotalPoints ?? 0,
            GradingStatus = submission.GradingStatus,
            Questions = submission.Questions.Select(q => new SubmissionQuestionDetailResponse
            {
                QuestionId = q.QuestionId,
                OrderIndex = q.OrderIndex,
                QuestionType = q.QuestionType,
                Points = q.Points,
                QuestionText = q.QuestionText,
                AttachmentPath = q.AttachmentPath,
                CorrectOptionIndex = q.CorrectOptionIndex,
                CorrectAnswer = q.CorrectAnswer,
                Options = q.Options.Select(o => new SubmissionOptionDetailResponse
                {
                    OptionId = o.OptionId,
                    OrderIndex = o.OrderIndex,
                    OptionText = o.OptionText,
                    IsCorrect = o.IsCorrect
                }).ToList(),
                StudentAnswer = q.StudentAnswer is not null ? new SubmissionAnswerDetailResponse
                {
                    AnswerId = q.StudentAnswer.AnswerId,
                    ChosenOptionIndex = q.StudentAnswer.ChosenOptionIndex,
                    TextAnswer = q.StudentAnswer.TextAnswer,
                    IsCorrect = q.StudentAnswer.IsCorrect,
                    Score = q.StudentAnswer.Score
                } : null,
                Score = q.StudentAnswer?.Score
            }).ToList()
        };
    }

    public async Task<CheatingDetectionReportResponse> GetReportBySubmissionIdAsync(Guid courseId, Guid userId, Guid quizId, Guid submissionId, CancellationToken cancellationToken = default)
    {
        var course = await CourseHelper.GetCourseOrThrowAsync(_unitOfWork, courseId, cancellationToken);
        var enrollment = await CourseHelper.GetEnrollmentIfNotCreatorAsync(_enrollmentRepository, course, userId, cancellationToken);
        CourseHelper.EnsureCreatorOrInstructorAccess(course, userId, enrollment);

        var report = await _quizRepository.GetCheatingReportBySubmissionIdAsync(submissionId, cancellationToken);
        if (report is null)
            throw NotFoundException.ForEntity<CheatingDetectionReport>(submissionId);

        return new CheatingDetectionReportResponse
        {
            SubmissionId = report.SubmissionId,
            StudentFullName = report.StudentFullName,
            StudentIdInCourse = report.StudentIdInCourse,
            RiskScore = report.RiskScore,
            SuspiciousBehavior = report.SuspiciousBehavior,
            DetectedObjects = report.DetectedObjects,
            ReportJson = report.ReportJson
        };
    }

    #region Private Helpers

    private static void ValidateQuizExists(Quiz? quiz, Guid quizId)
    {
        if (quiz is null)
            throw NotFoundException.ForEntity<Quiz>(quizId);

        if (quiz.IsDeleted)
            throw new BusinessRuleException("QuizDeleted", "This quiz has been deleted.");
    }

    private static void ValidateQuizBelongsToCourse(Quiz quiz, Guid courseId)
    {
        if (quiz.CourseId != courseId)
            throw new BusinessRuleException("QuizNotInCourse", "This quiz does not belong to the specified course.");
    }

    private static void ValidateCheatDetectionChange(Quiz existingQuiz, bool newEnableCheatDetection, DateTime newEndDateTime)
    {
        if (!existingQuiz.EnableCheatDetection && newEnableCheatDetection && DateTime.UtcNow > newEndDateTime)
            throw new BusinessRuleException("CheatDetectionChangeNotAllowed", "Cannot enable cheat detection after the quiz end date time has passed.");
    }

    private static void ValidateNoStructuralChangesWithSubmissions(
        Quiz existingQuiz,
        CreateOrUpdateQuizRequest request,
        GradeItem? gradeItem,
        Dictionary<int, FileUploadRequest>? attachments)
    {
        if (request.EnableCheatDetection != existingQuiz.EnableCheatDetection
            || (gradeItem is not null && request.TotalPoints != gradeItem.TotalPoints)
            || !QuestionsMatchExisting(existingQuiz.Questions, request.Questions, attachments))
        {
            throw new BusinessRuleException(
                "QuizHasSubmissions",
                "Cannot modify questions, total points, or proctoring settings after students have submitted.");
        }
    }

    private static bool QuestionsMatchExisting(
        ICollection<QuizQuestion> existingQuestions,
        List<QuizQuestionDto> incomingQuestions,
        Dictionary<int, FileUploadRequest>? attachments)
    {
        if (attachments is { Count: > 0 })
            return false;

        var existing = existingQuestions.Where(q => !q.IsDeleted).OrderBy(q => q.OrderIndex).ToList();
        var incoming = incomingQuestions.OrderBy(q => q.OrderIndex).ToList();
        if (existing.Count != incoming.Count)
            return false;

        for (int i = 0; i < existing.Count; i++)
        {
            var ex = existing[i];
            var inc = incoming[i];

            if (ex.OrderIndex != inc.OrderIndex
                || ex.QuestionType != inc.QuestionType
                || ex.Points != inc.Points
                || !string.Equals(ex.QuestionText.Trim(), inc.QuestionText.Trim(), StringComparison.Ordinal)
                || !string.Equals(ex.AttachmentPath?.Trim() ?? string.Empty, inc.AttachmentPath?.Trim() ?? string.Empty, StringComparison.Ordinal))
            {
                return false;
            }

            if (ex.QuestionType == QuestionType.MCQ)
            {
                if (ex.CorrectOptionIndex != inc.CorrectOptionIndex)
                    return false;

                var exOpts = ex.Options.Where(o => !o.IsDeleted).OrderBy(o => o.OrderIndex).ToList();
                var incOpts = inc.Options.OrderBy(o => o.OrderIndex).ToList();
                if (exOpts.Count != incOpts.Count)
                    return false;

                for (int j = 0; j < exOpts.Count; j++)
                {
                    if (exOpts[j].OrderIndex != incOpts[j].OrderIndex
                        || !string.Equals(exOpts[j].OptionText.Trim(), incOpts[j].OptionText.Trim(), StringComparison.Ordinal))
                    {
                        return false;
                    }
                }
            }
            else if (!string.Equals(ex.CorrectAnswer?.Trim() ?? string.Empty, inc.CorrectAnswer?.Trim() ?? string.Empty, StringComparison.Ordinal))
            {
                return false;
            }
        }

        return true;
    }

    private void HardDeleteExistingQuestionsAndOptions(Quiz quiz)
    {
        foreach (var question in quiz.Questions.ToList())
        {
            _unitOfWork.Repository<QuestionOption, Guid>().HardDeleteRange(question.Options);
            _unitOfWork.Repository<QuizQuestion, Guid>().HardDelete(question);
        }
    }

    private static QuizQuestion BuildQuestion(Guid quizId, QuizQuestionDto dto)
    {
        return QuizQuestion.Create(
            quizId,
            dto.OrderIndex,
            dto.QuestionType,
            dto.Points,
            dto.QuestionText,
            dto.AttachmentPath,
            dto.CorrectOptionIndex,
            dto.QuestionType == QuestionType.MCQ ? dto.Options.Count : null,
            dto.CorrectAnswer);
    }

    private static void CreateQuestionsAndOptions(Guid quizId, List<QuizQuestionDto> questions)
    {
    }

    private static bool IsStudentAccess(Guid creatorId, Guid userId, Domain.Entities.CourseManagement.CourseEnrollment? enrollment)
    {
        if (creatorId == userId)
            return false;

        if (enrollment is null)
            return false;

        return enrollment.Role == CourseRole.Student &&
               enrollment.EnrollmentStatus == EnrollmentStatus.Accepted &&
               !enrollment.IsDeleted;
    }

    private static void EnsureStudentCanAccessQuiz(Domain.Entities.CourseManagement.CourseEnrollment enrollment, Quiz quiz)
    {
        if (enrollment.EnrollmentStatus != EnrollmentStatus.Accepted || enrollment.IsDeleted)
            throw new ForbiddenException("You must be an accepted member of this course to view quiz details.");

        if (quiz.Status != QuizStatus.Launched && quiz.Status != QuizStatus.Ended)
            throw new ForbiddenException("This quiz is not available yet.");

        if (quiz.Status == QuizStatus.Launched && (DateTime.UtcNow < quiz.StartDateTime || DateTime.UtcNow > quiz.DeadlineWithGrace))
            throw new BusinessRuleException("QuizNotActive", "You can only access quiz details during the quiz active window.");
    }

    private static List<QuizListItemResponse> BuildStudentQuizList(List<Quiz> quizzes, Dictionary<Guid, bool> submissionMap)
    {
        return quizzes.Select(q => new QuizListItemResponse
        {
            Id = q.Id,
            Title = q.Title,
            Description = q.Description,
            StartDateTime = q.StartDateTime,
            DurationMinutes = q.DurationMinutes,
            TotalPoints = q.GradeItem?.TotalPoints ?? 0,
            NumberOfQuestions = q.NumberOfQuestions,
            QuizType = q.QuizType.ToString(),
            EnableAutoGradingForWrittenQuestions = q.EnableAutoGradingForWrittenQuestions,
            EnableCheatDetection = q.EnableCheatDetection,
            IsPublished = q.GradeItem != null && !q.GradeItem.IsDeleted && q.GradeItem.IsPublished,
            Status = q.Status.ToString(),
            DisplayStatus = q.HasEnded ? "Disabled" : (q.IsActive ? "Enabled" : "Disabled"),
            SubmissionStatus = submissionMap.TryGetValue(q.Id, out var hasSub) && hasSub ? "Submitted" : "Pending",
            CreatedOn = q.CreatedOn
        }).ToList();
    }

    private static List<QuizListItemResponse> BuildInstructorQuizList(List<Quiz> quizzes)
    {
        return quizzes.Select(q => new QuizListItemResponse
        {
            Id = q.Id,
            Title = q.Title,
            Description = q.Description,
            StartDateTime = q.StartDateTime,
            DurationMinutes = q.DurationMinutes,
            TotalPoints = q.GradeItem?.TotalPoints ?? 0,
            NumberOfQuestions = q.NumberOfQuestions,
            QuizType = q.QuizType.ToString(),
            EnableAutoGradingForWrittenQuestions = q.EnableAutoGradingForWrittenQuestions,
            EnableCheatDetection = q.EnableCheatDetection,
            IsPublished = q.GradeItem != null && !q.GradeItem.IsDeleted && q.GradeItem.IsPublished,
            Status = q.Status.ToString(),
            CreatedOn = q.CreatedOn
        }).ToList();
    }

    private static QuizDetailResponse BuildQuizDetailResponse(Quiz quiz, bool isStudent, Guid userId)
    {
        var questions = quiz.Questions.ToList();

        if (isStudent && quiz.RandomizeQuestions)
        {
            var seed = quiz.Id.GetHashCode() ^ userId.GetHashCode();
            var random = new Random(seed);
            questions = questions.OrderBy(q => random.Next()).ToList();
        }
        else
        {
            questions = questions.OrderBy(q => q.OrderIndex).ToList();
        }

        bool hideCorrectAnswers = isStudent && (!quiz.ShowCorrectAnswers || !quiz.HasEnded);

        return new QuizDetailResponse
        {
            Id = quiz.Id,
            Title = quiz.Title,
            Description = quiz.Description,
            StartDateTime = quiz.StartDateTime,
            DurationMinutes = quiz.DurationMinutes,
            TotalPoints = quiz.GradeItem?.TotalPoints ?? 0,
            NumberOfQuestions = quiz.NumberOfQuestions,
            QuizType = quiz.QuizType.ToString(),
            RandomizeQuestions = quiz.RandomizeQuestions,
            ShowCorrectAnswers = quiz.ShowCorrectAnswers,
            EnableAutoGradingForWrittenQuestions = quiz.EnableAutoGradingForWrittenQuestions,
            EnableCheatDetection = quiz.EnableCheatDetection,
            IsPublished = quiz.GradeItem != null && !quiz.GradeItem.IsDeleted && quiz.GradeItem.IsPublished,
            Status = quiz.Status.ToString(),
            CreatedOn = quiz.CreatedOn,
            Questions = questions.Select(q => new QuizQuestionResponse
            {
                Id = q.Id,
                OrderIndex = q.OrderIndex, 
                QuestionType = q.QuestionType.ToString(),
                Points = q.Points,
                QuestionText = q.QuestionText,
                AttachmentPath = q.AttachmentPath,
                CorrectOptionIndex = hideCorrectAnswers ? null : q.CorrectOptionIndex,
                CorrectAnswer = hideCorrectAnswers ? null : q.CorrectAnswer,
                Options = q.QuestionType == QuestionType.MCQ
                    ? q.Options.OrderBy(o => o.OrderIndex).Select(o => new QuizQuestionOptionResponse
                    {
                        Id = o.Id,
                        OrderIndex = o.OrderIndex,
                        OptionText = o.OptionText,
                        IsCorrect = hideCorrectAnswers ? false : o.IsCorrect
                    }).ToList()
                    : []
            }).ToList()
        };
    }

    #endregion
}
