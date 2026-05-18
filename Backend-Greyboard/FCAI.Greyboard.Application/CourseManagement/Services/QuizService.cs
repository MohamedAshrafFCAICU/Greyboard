using FCAI.Greyboard.Application.Abstraction.SharedKernel.Services;
using Greyboard.Application.Abstractions.CourseManagement.DTOs;
using Greyboard.Application.Abstractions.CourseManagement.Services;
using Greyboard.Application.Abstractions.SharedKernel.Constants;
using Greyboard.Application.CourseManagement.Helpers;
using Greyboard.Application.SharedKernel.Exceptions;
using Greyboard.Domain.Entities.Classwork;
using Greyboard.Domain.Entities.Classwork.Enums;
using Greyboard.Domain.Entities.CourseManagement.Enums;
using Greyboard.Domain.SharedKernel.Interfaces;
using Microsoft.Extensions.Logging;

namespace Greyboard.Application.CourseManagement.Services;

public class QuizService : IQuizService
{
    private readonly IUnitOfWork _unitOfWork;
    private readonly ICourseEnrollmentRepository _enrollmentRepository;
    private readonly IQuizRepository _quizRepository;
    private readonly IFileStorageService _fileStorageService;
    private readonly ILogger<QuizService> _logger;

    public QuizService(
        IUnitOfWork unitOfWork,
        ICourseEnrollmentRepository enrollmentRepository,
        IQuizRepository quizRepository,
        IFileStorageService fileStorageService,
        ILogger<QuizService> logger)
    {
        _unitOfWork = unitOfWork;
        _enrollmentRepository = enrollmentRepository;
        _quizRepository = quizRepository;
        _fileStorageService = fileStorageService;
        _logger = logger;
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
                request.TotalPoints,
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
                // Handle attachment upload if present
                if (attachments != null && attachments.TryGetValue(questionDto.OrderIndex, out var attachment))
                {
                    var fileExtension = Path.GetExtension(attachment.FileName);
                    var newFileName = $"{Guid.NewGuid()}{fileExtension}";
                    var subFolder = $"courses/{courseId}/quizzes/{quiz.Id}/questions";
                    
                    var fileOptions = new FileStorageOptions { SubFolder = subFolder, ContentType = attachment.ContentType };
                    var result = await _fileStorageService.SaveFileAsync(
                        attachment.Content, 
                        newFileName, 
                        SystemConstants.FileStorage.AttachmentsContainer, 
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

            await _unitOfWork.SaveChangesAsync(ct);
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

            ValidateCheatDetectionChange(quiz!, request.EnableCheatDetection);

            HardDeleteExistingQuestionsAndOptions(quiz!);

            quiz!.UpdateDetails(
                request.Title,
                request.Description,
                request.StartDateTime,
                request.DurationMinutes,
                request.TotalPoints,
                request.QuizType,
                request.RandomizeQuestions,
                request.ShowCorrectAnswers,
                request.EnableAutoGradingForWrittenQuestions,
                request.EnableCheatDetection);

            quiz.SetNumberOfQuestions(request.Questions.Count);

            foreach (var questionDto in request.Questions)
            {
                // Handle attachment upload if present
                if (attachments != null && attachments.TryGetValue(questionDto.OrderIndex, out var attachment))
                {
                    var fileExtension = Path.GetExtension(attachment.FileName);
                    var newFileName = $"{Guid.NewGuid()}{fileExtension}";
                    var subFolder = $"courses/{courseId}/quizzes/{quiz.Id}/questions";
                    
                    var fileOptions = new FileStorageOptions { SubFolder = subFolder, ContentType = attachment.ContentType };
                    var result = await _fileStorageService.SaveFileAsync(
                        attachment.Content, 
                        newFileName, 
                        SystemConstants.FileStorage.AttachmentsContainer, 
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

            await _unitOfWork.SaveChangesAsync(ct);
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
        await _unitOfWork.SaveChangesAsync(cancellationToken);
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
            return BuildQuizDetailResponse(quiz!);
        }

        CourseHelper.EnsureCreatorOrInstructorAccess(course, userId, enrollment);
        return BuildQuizDetailResponse(quiz!);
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

    private static void ValidateCheatDetectionChange(Quiz existingQuiz, bool newEnableCheatDetection)
    {
        if (!existingQuiz.EnableCheatDetection && newEnableCheatDetection && DateTime.UtcNow > existingQuiz.EndDateTime)
            throw new BusinessRuleException("CheatDetectionChangeNotAllowed", "Cannot enable cheat detection after the quiz end date time has passed.");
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

        if (quiz.Status != QuizStatus.Launched)
            throw new ForbiddenException("This quiz is not available yet.");

        if (DateTime.UtcNow < quiz.StartDateTime || DateTime.UtcNow > quiz.EndDateTime)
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
            TotalPoints = q.TotalPoints,
            NumberOfQuestions = q.NumberOfQuestions,
            QuizType = q.QuizType.ToString(),
            EnableAutoGradingForWrittenQuestions = q.EnableAutoGradingForWrittenQuestions,
            EnableCheatDetection = q.EnableCheatDetection,
            Status = q.Status.ToString(),
            DisplayStatus = q.Status == QuizStatus.Launched ? "Enabled" : "Disabled",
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
            TotalPoints = q.TotalPoints,
            NumberOfQuestions = q.NumberOfQuestions,
            QuizType = q.QuizType.ToString(),
            EnableAutoGradingForWrittenQuestions = q.EnableAutoGradingForWrittenQuestions,
            EnableCheatDetection = q.EnableCheatDetection,
            Status = q.Status.ToString(),
            CreatedOn = q.CreatedOn
        }).ToList();
    }

    private static QuizDetailResponse BuildQuizDetailResponse(Quiz quiz)
    {
        return new QuizDetailResponse
        {
            Id = quiz.Id,
            Title = quiz.Title,
            Description = quiz.Description,
            StartDateTime = quiz.StartDateTime,
            DurationMinutes = quiz.DurationMinutes,
            TotalPoints = quiz.TotalPoints,
            NumberOfQuestions = quiz.NumberOfQuestions,
            QuizType = quiz.QuizType.ToString(),
            RandomizeQuestions = quiz.RandomizeQuestions,
            ShowCorrectAnswers = quiz.ShowCorrectAnswers,
            EnableAutoGradingForWrittenQuestions = quiz.EnableAutoGradingForWrittenQuestions,
            EnableCheatDetection = quiz.EnableCheatDetection,
            Status = quiz.Status.ToString(),
            CreatedOn = quiz.CreatedOn,
            Questions = quiz.Questions.OrderBy(q => q.OrderIndex).Select(q => new QuizQuestionResponse
            {
                Id = q.Id,
                OrderIndex = q.OrderIndex,
                QuestionType = q.QuestionType.ToString(),
                Points = q.Points,
                QuestionText = q.QuestionText,
                AttachmentPath = q.AttachmentPath,
                CorrectOptionIndex = q.CorrectOptionIndex,
                CorrectAnswer = q.CorrectAnswer,
                Options = q.QuestionType == QuestionType.MCQ
                    ? q.Options.OrderBy(o => o.OrderIndex).Select(o => new QuizQuestionOptionResponse
                    {
                        Id = o.Id,
                        OrderIndex = o.OrderIndex,
                        OptionText = o.OptionText,
                        IsCorrect = o.IsCorrect
                    }).ToList()
                    : []
            }).ToList()
        };
    }

    #endregion
}
