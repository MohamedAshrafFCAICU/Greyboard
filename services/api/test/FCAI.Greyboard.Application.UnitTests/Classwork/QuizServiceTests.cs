using System;
using System.Collections.Generic;
using System.Linq;
using System.Linq.Expressions;
using System.Threading;
using System.Threading.Tasks;
using FluentAssertions;
using Microsoft.Extensions.Logging;
using Moq;
using Xunit;
using FCAI.Greyboard.Application.Abstraction.SharedKernel.Services;
using FCAI.Greyboard.Domain.Repositories;
using Greyboard.Application.Abstractions.Admin.Services;
using Greyboard.Application.Abstractions.CourseManagement.DTOs;
using Greyboard.Application.Abstractions.Calendar.Services;
using Greyboard.Application.Abstractions.UserManagement.Services;
using Greyboard.Application.Abstractions.UserManagement.DTOs;
using Greyboard.Application.CourseManagement.Services;
using Greyboard.Application.SharedKernel.Exceptions;
using Greyboard.Domain.Entities.CourseManagement;
using Greyboard.Domain.Entities.CourseManagement.Enums;
using Greyboard.Domain.Entities.Admin.Enums;
using FCAI.Greyboard.Domain.Entities.Classwork.Quiz;
using FCAI.Greyboard.Domain.Entities.Classwork.Quiz.Enums;
using FCAI.Greyboard.Domain.Entities.Classwork.Grade;
using FCAI.Greyboard.Domain.Entities.Classwork.Grade.Enums;
using INotificationService = Greyboard.Application.Abstractions.Notifications.Services.INotificationService;
using Greyboard.Application.Abstractions.CourseManagement.Services;

namespace FCAI.Greyboard.Application.UnitTests.Classwork
{
    public class QuizServiceTests
    {
        private readonly Mock<IUnitOfWork> _unitOfWorkMock;
        private readonly Mock<ICourseEnrollmentRepository> _enrollmentRepositoryMock;
        private readonly Mock<IQuizRepository> _quizRepositoryMock;
        private readonly Mock<IFileStorageService> _fileStorageServiceMock;
        private readonly Mock<ICheatingDetectionPublisher> _cheatingPublisherMock;
        private readonly Mock<ICourseCalendarService> _calendarServiceMock;
        private readonly Mock<IIdentityService> _identityServiceMock;
        private readonly Mock<IAuditLogger> _auditLoggerMock;
        private readonly Mock<INotificationService> _notificationServiceMock;
        private readonly Mock<IGradeRepository> _gradeRepositoryMock;
        private readonly Mock<ILogger<QuizService>> _loggerMock;
        private readonly QuizService _sut;

        public QuizServiceTests()
        {
            _unitOfWorkMock = new Mock<IUnitOfWork>();
            _enrollmentRepositoryMock = new Mock<ICourseEnrollmentRepository>();
            _quizRepositoryMock = new Mock<IQuizRepository>();
            _fileStorageServiceMock = new Mock<IFileStorageService>();
            _cheatingPublisherMock = new Mock<ICheatingDetectionPublisher>();
            _calendarServiceMock = new Mock<ICourseCalendarService>();
            _identityServiceMock = new Mock<IIdentityService>();
            _auditLoggerMock = new Mock<IAuditLogger>();
            _notificationServiceMock = new Mock<INotificationService>();
            _gradeRepositoryMock = new Mock<IGradeRepository>();
            _loggerMock = new Mock<ILogger<QuizService>>();

            _identityServiceMock.Setup(i => i.GetUserProfileAsync(It.IsAny<Guid>(), It.IsAny<CancellationToken>()))
                .ReturnsAsync(new UserProfileResponse { FirstName = "John", LastName = "Doe" });

            _unitOfWorkMock.Setup(u => u.ExecuteInTransactionAsync(It.IsAny<Func<CancellationToken, Task>>(), It.IsAny<CancellationToken>()))
                .Returns((Func<CancellationToken, Task> action, CancellationToken ct) => action(ct));

            _sut = new QuizService(
                _unitOfWorkMock.Object,
                _enrollmentRepositoryMock.Object,
                _quizRepositoryMock.Object,
                _fileStorageServiceMock.Object,
                _cheatingPublisherMock.Object,
                _identityServiceMock.Object,
                _auditLoggerMock.Object,
                _loggerMock.Object,
                _gradeRepositoryMock.Object,
                _calendarServiceMock.Object,
                _notificationServiceMock.Object);
        }

        #region CreateQuizAsync Tests

        [Fact]
        public async Task CreateQuizAsync_WhenUserIsStudent_ThrowsForbiddenException()
        {
            var courseId = Guid.NewGuid();
            var userId = Guid.NewGuid();
            var course = Course.Create(Guid.NewGuid(), "Test", "CODE", StudentIdGenerationType.Auto, "TC", "Desc", 100, false, null, CourseVisibility.Public, null, null, null);
            typeof(Course).GetProperty("Id").SetValue(course, courseId);

            var courseRepoMock = new Mock<IGenericRepository<Course, Guid>>();
            courseRepoMock.Setup(r => r.GetByIdAsync(courseId, It.IsAny<CancellationToken>())).ReturnsAsync(course);
            _unitOfWorkMock.Setup(u => u.Repository<Course, Guid>()).Returns(courseRepoMock.Object);

            var enrollment = CourseEnrollment.Create(courseId, userId);
            enrollment.Accept(Guid.NewGuid());

            _enrollmentRepositoryMock.Setup(r => r.GetEnrollmentAsync(courseId, userId, It.IsAny<CancellationToken>()))
                .ReturnsAsync(enrollment);

            var request = new CreateOrUpdateQuizRequest { Title = "Q1", StartDateTime = DateTime.UtcNow, DurationMinutes = 10 };
            Func<Task> act = async () => await _sut.CreateQuizAsync(courseId, userId, request, null);

            await act.Should().ThrowAsync<ForbiddenException>();
        }

        [Fact]
        public async Task CreateQuizAsync_WhenValidRequest_CreatesQuizAndGradeItem()
        {
            var courseId = Guid.NewGuid();
            var userId = Guid.NewGuid();
            var course = Course.Create(userId, "Test", "CODE", StudentIdGenerationType.Auto, "TC", "Desc", 100, false, null, CourseVisibility.Public, null, null, null);
            typeof(Course).GetProperty("Id").SetValue(course, courseId);

            var courseRepoMock = new Mock<IGenericRepository<Course, Guid>>();
            courseRepoMock.Setup(r => r.GetByIdAsync(courseId, It.IsAny<CancellationToken>())).ReturnsAsync(course);
            _unitOfWorkMock.Setup(u => u.Repository<Course, Guid>()).Returns(courseRepoMock.Object);

            var quizRepoMock = new Mock<IGenericRepository<Quiz, Guid>>();
            var questionRepoMock = new Mock<IGenericRepository<QuizQuestion, Guid>>();
            var optionRepoMock = new Mock<IGenericRepository<QuestionOption, Guid>>();
            var gradeItemRepoMock = new Mock<IGenericRepository<GradeItem, Guid>>();

            _unitOfWorkMock.Setup(u => u.Repository<Quiz, Guid>()).Returns(quizRepoMock.Object);
            _unitOfWorkMock.Setup(u => u.Repository<QuizQuestion, Guid>()).Returns(questionRepoMock.Object);
            _unitOfWorkMock.Setup(u => u.Repository<QuestionOption, Guid>()).Returns(optionRepoMock.Object);
            _unitOfWorkMock.Setup(u => u.Repository<GradeItem, Guid>()).Returns(gradeItemRepoMock.Object);

            _gradeRepositoryMock.Setup(g => g.GetMaxOrderIndexAsync(courseId, It.IsAny<CancellationToken>())).ReturnsAsync(1);

            var request = new CreateOrUpdateQuizRequest 
            { 
                Title = "Q1", 
                StartDateTime = DateTime.UtcNow, 
                DurationMinutes = 10,
                Questions = new List<QuizQuestionDto>
                {
                    new QuizQuestionDto { OrderIndex = 1, QuestionType = QuestionType.MCQ, Points = 5, Options = new List<QuizQuestionOptionDto>() }
                }
            };

            await _sut.CreateQuizAsync(courseId, userId, request, null);

            quizRepoMock.Verify(r => r.AddAsync(It.IsAny<Quiz>(), It.IsAny<CancellationToken>()), Times.Once);
            questionRepoMock.Verify(r => r.AddAsync(It.IsAny<QuizQuestion>(), It.IsAny<CancellationToken>()), Times.Once);
            gradeItemRepoMock.Verify(r => r.AddAsync(It.IsAny<GradeItem>(), It.IsAny<CancellationToken>()), Times.Once);
            _unitOfWorkMock.Verify(u => u.SaveChangesAsync(It.IsAny<CancellationToken>()), Times.Once);
            _calendarServiceMock.Verify(c => c.SyncQuizEventAsync(courseId, userId, It.IsAny<Guid>(), "Q1", request.StartDateTime, 10, It.IsAny<CancellationToken>()), Times.Once);
        }

        #endregion

        #region SubmitQuizAsync Tests

        [Fact]
        public async Task SubmitQuizAsync_WhenNotEnrolled_ThrowsForbiddenException()
        {
            var courseId = Guid.NewGuid();
            var userId = Guid.NewGuid();
            var quizId = Guid.NewGuid();
            var course = Course.Create(userId, "Test", "CODE", StudentIdGenerationType.Auto, "TC", "Desc", 100, false, null, CourseVisibility.Public, null, null, null);
            typeof(Course).GetProperty("Id").SetValue(course, courseId);

            var courseRepoMock = new Mock<IGenericRepository<Course, Guid>>();
            courseRepoMock.Setup(r => r.GetByIdAsync(courseId, It.IsAny<CancellationToken>())).ReturnsAsync(course);
            _unitOfWorkMock.Setup(u => u.Repository<Course, Guid>()).Returns(courseRepoMock.Object);

            _enrollmentRepositoryMock.Setup(r => r.GetEnrollmentAsync(courseId, userId, It.IsAny<CancellationToken>()))
                .ReturnsAsync((CourseEnrollment)null);

            var request = new SubmitQuizRequest { Answers = new List<QuizAnswerDto>() };
            Func<Task> act = async () => await _sut.SubmitQuizAsync(courseId, userId, quizId, request, null);

            await act.Should().ThrowAsync<ForbiddenException>();
        }

        [Fact]
        public async Task SubmitQuizAsync_WhenQuizNotLaunched_ThrowsBusinessRuleException()
        {
            var courseId = Guid.NewGuid();
            var userId = Guid.NewGuid();
            var quizId = Guid.NewGuid();
            var course = Course.Create(Guid.NewGuid(), "Test", "CODE", StudentIdGenerationType.Auto, "TC", "Desc", 100, false, null, CourseVisibility.Public, null, null, null);
            typeof(Course).GetProperty("Id").SetValue(course, courseId);

            var enrollment = CourseEnrollment.Create(courseId, userId);
            enrollment.Accept(Guid.NewGuid());

            var courseRepoMock = new Mock<IGenericRepository<Course, Guid>>();
            courseRepoMock.Setup(r => r.GetByIdAsync(courseId, It.IsAny<CancellationToken>())).ReturnsAsync(course);
            _unitOfWorkMock.Setup(u => u.Repository<Course, Guid>()).Returns(courseRepoMock.Object);

            _enrollmentRepositoryMock.Setup(r => r.GetEnrollmentAsync(courseId, userId, It.IsAny<CancellationToken>()))
                .ReturnsAsync(enrollment);

            var quiz = Quiz.Create(courseId, Guid.NewGuid(), "Q1", DateTime.UtcNow.AddDays(1), 10, QuizType.MCQOnly, "Desc", false, false, false, false);
            typeof(Quiz).GetProperty("Id").SetValue(quiz, quizId);

            _quizRepositoryMock.Setup(r => r.GetQuizWithQuestionsAndOptionsAsync(quizId, It.IsAny<CancellationToken>())).ReturnsAsync(quiz);

            var request = new SubmitQuizRequest { Answers = new List<QuizAnswerDto>() };
            Func<Task> act = async () => await _sut.SubmitQuizAsync(courseId, userId, quizId, request, null);

            await act.Should().ThrowAsync<BusinessRuleException>().WithMessage("*yet*");
        }

        [Fact]
        public async Task GetQuizzesAndDetail_ProjectsIsPublishedFromGradeItem()
        {
            var courseId = Guid.NewGuid();
            var userId = Guid.NewGuid();
            var q1Id = Guid.NewGuid();
            var q2Id = Guid.NewGuid();

            var course = Course.Create(userId, "Test", "CODE", StudentIdGenerationType.Auto, "TC", "Desc", 100, false, null, CourseVisibility.Public, null, null, null);
            typeof(Course).GetProperty("Id").SetValue(course, courseId);

            var courseRepoMock = new Mock<IGenericRepository<Course, Guid>>();
            courseRepoMock.Setup(r => r.GetByIdAsync(courseId, It.IsAny<CancellationToken>())).ReturnsAsync(course);
            _unitOfWorkMock.Setup(u => u.Repository<Course, Guid>()).Returns(courseRepoMock.Object);

            var q1 = Quiz.Create(courseId, userId, "Quiz 1", DateTime.UtcNow.AddDays(-1), 15, QuizType.MCQOnly, "Desc", false, false, false, false);
            typeof(Quiz).GetProperty("Id").SetValue(q1, q1Id);
            var gi1 = GradeItem.Create(courseId, "Quiz 1", 10m, GradeItemType.Quiz, isPublished: true, quizId: q1Id);
            typeof(Quiz).GetProperty("GradeItem").SetValue(q1, gi1);

            var q2 = Quiz.Create(courseId, userId, "Quiz 2", DateTime.UtcNow.AddDays(1), 15, QuizType.MCQOnly, "Desc", false, false, false, false);
            typeof(Quiz).GetProperty("Id").SetValue(q2, q2Id);
            var gi2 = GradeItem.Create(courseId, "Quiz 2", 10m, GradeItemType.Quiz, isPublished: false, quizId: q2Id);
            typeof(Quiz).GetProperty("GradeItem").SetValue(q2, gi2);

            _quizRepositoryMock
                .Setup(r => r.GetQuizzesByCourseIdAsync(courseId, It.IsAny<CancellationToken>()))
                .ReturnsAsync(new List<Quiz> { q1, q2 });
            _quizRepositoryMock
                .Setup(r => r.GetQuizWithQuestionsAndOptionsAsync(q1Id, It.IsAny<CancellationToken>()))
                .ReturnsAsync(q1);

            var list = await _sut.GetQuizzesAsync(courseId, userId);
            list.Should().HaveCount(2);
            list.Single(q => q.Id == q1Id).IsPublished.Should().BeTrue();
            list.Single(q => q.Id == q2Id).IsPublished.Should().BeFalse();

            var detail = await _sut.GetQuizByIdAsync(courseId, userId, q1Id);
            detail.IsPublished.Should().BeTrue();
        }

        #endregion

        #region UpdateQuizAsync Reactivation & Safety Tests

        private (Course course, Quiz quiz, GradeItem gradeItem, Mock<IGenericRepository<QuizQuestion, Guid>> questionRepo, Mock<IGenericRepository<QuestionOption, Guid>> optionRepo) SetupUpdateQuizFixture(
            Guid courseId,
            Guid userId,
            Guid quizId,
            DateTime startUtc,
            int durationMinutes,
            QuizStatus initialStatus,
            bool enableCheatDetection = false,
            bool isPublished = false,
            bool hasSubmissions = false)
        {
            var course = Course.Create(userId, "Test", "CODE", StudentIdGenerationType.Auto, "TC", "Desc", 100, false, null, CourseVisibility.Public, null, null, null);
            typeof(Course).GetProperty("Id")!.SetValue(course, courseId);

            var courseRepoMock = new Mock<IGenericRepository<Course, Guid>>();
            courseRepoMock.Setup(r => r.GetByIdAsync(courseId, It.IsAny<CancellationToken>())).ReturnsAsync(course);
            _unitOfWorkMock.Setup(u => u.Repository<Course, Guid>()).Returns(courseRepoMock.Object);

            var quiz = Quiz.Create(courseId, userId, "Quiz 1", startUtc, durationMinutes, QuizType.MCQOnly, "Desc", false, false, false, enableCheatDetection);
            typeof(Quiz).GetProperty("Id")!.SetValue(quiz, quizId);
            if (initialStatus == QuizStatus.Launched) quiz.Launch();
            else if (initialStatus == QuizStatus.Ended) quiz.End();

            var q1 = QuizQuestion.Create(quizId, 0, QuestionType.MCQ, 10m, "2+2?", null, 1, 2, null);
            q1.Options = new List<QuestionOption>
            {
                QuestionOption.Create(q1.Id, 0, "3", false),
                QuestionOption.Create(q1.Id, 1, "4", true)
            };
            quiz.Questions = new List<QuizQuestion> { q1 };
            quiz.SetNumberOfQuestions(1);

            _quizRepositoryMock
                .Setup(r => r.GetQuizWithQuestionsAndOptionsForUpdateAsync(quizId, It.IsAny<CancellationToken>()))
                .ReturnsAsync(quiz);

            var gradeItem = GradeItem.Create(courseId, "Quiz 1", 10m, GradeItemType.Quiz, isPublished: isPublished, quizId: quizId);
            var gradeItemRepoMock = new Mock<IGenericRepository<GradeItem, Guid>>();
            gradeItemRepoMock
                .Setup(r => r.GetFirstOrDefaultAsync(It.IsAny<Expression<Func<GradeItem, bool>>>(), It.IsAny<CancellationToken>()))
                .ReturnsAsync(gradeItem);
            gradeItemRepoMock
                .Setup(r => r.GetByIdForUpdateAsync(gradeItem.Id, It.IsAny<CancellationToken>()))
                .ReturnsAsync(gradeItem);
            _unitOfWorkMock.Setup(u => u.Repository<GradeItem, Guid>()).Returns(gradeItemRepoMock.Object);

            var submissionRepoMock = new Mock<IGenericRepository<QuizSubmission, Guid>>();
            submissionRepoMock
                .Setup(r => r.ExistsAsync(It.IsAny<Expression<Func<QuizSubmission, bool>>>(), It.IsAny<CancellationToken>()))
                .ReturnsAsync(hasSubmissions);
            _unitOfWorkMock.Setup(u => u.Repository<QuizSubmission, Guid>()).Returns(submissionRepoMock.Object);

            var questionRepoMock = new Mock<IGenericRepository<QuizQuestion, Guid>>();
            var optionRepoMock = new Mock<IGenericRepository<QuestionOption, Guid>>();
            _unitOfWorkMock.Setup(u => u.Repository<QuizQuestion, Guid>()).Returns(questionRepoMock.Object);
            _unitOfWorkMock.Setup(u => u.Repository<QuestionOption, Guid>()).Returns(optionRepoMock.Object);

            return (course, quiz, gradeItem, questionRepoMock, optionRepoMock);
        }

        private static CreateOrUpdateQuizRequest BuildMatchingUpdateRequest(Guid quizId, DateTime startUtc, int durationMinutes, decimal totalPoints = 10m, bool enableCheatDetection = false, string questionText = "2+2?")
            => new()
            {
                QuizId = quizId,
                Title = "Quiz 1",
                Description = "Desc",
                StartDateTime = startUtc,
                DurationMinutes = durationMinutes,
                TotalPoints = totalPoints,
                QuizType = QuizType.MCQOnly,
                EnableCheatDetection = enableCheatDetection,
                Questions = new List<QuizQuestionDto>
                {
                    new()
                    {
                        OrderIndex = 0,
                        QuestionType = QuestionType.MCQ,
                        Points = totalPoints,
                        QuestionText = questionText,
                        CorrectOptionIndex = 1,
                        Options = new List<QuizQuestionOptionDto>
                        {
                            new() { OrderIndex = 0, OptionText = "3", IsCorrect = false },
                            new() { OrderIndex = 1, OptionText = "4", IsCorrect = true }
                        }
                    }
                }
            };

        [Fact]
        public async Task UpdateQuizAsync_WhenEndedQuizRescheduledToFuture_TransitionsToPendingAndAllowsCheatDetection()
        {
            var courseId = Guid.NewGuid();
            var userId = Guid.NewGuid();
            var quizId = Guid.NewGuid();
            var (_, quiz, _, questionRepo, _) = SetupUpdateQuizFixture(
                courseId, userId, quizId, DateTime.UtcNow.AddDays(-2), 15, QuizStatus.Ended, enableCheatDetection: false);

            var request = BuildMatchingUpdateRequest(quizId, DateTime.UtcNow.AddHours(2), 30, enableCheatDetection: true);

            await _sut.UpdateQuizAsync(courseId, userId, request, null);

            quiz.Status.Should().Be(QuizStatus.Pending);
            quiz.EnableCheatDetection.Should().BeTrue();
            questionRepo.Verify(r => r.HardDelete(It.IsAny<QuizQuestion>()), Times.Once);
        }

        [Fact]
        public async Task UpdateQuizAsync_WhenEndedQuizExtendedIntoActiveWindow_TransitionsToLaunched()
        {
            var courseId = Guid.NewGuid();
            var userId = Guid.NewGuid();
            var quizId = Guid.NewGuid();
            var (_, quiz, _, _, _) = SetupUpdateQuizFixture(
                courseId, userId, quizId, DateTime.UtcNow.AddDays(-1), 15, QuizStatus.Ended);

            var request = BuildMatchingUpdateRequest(quizId, DateTime.UtcNow.AddMinutes(-5), 30);

            await _sut.UpdateQuizAsync(courseId, userId, request, null);

            quiz.Status.Should().Be(QuizStatus.Launched);
        }

        [Fact]
        public async Task UpdateQuizAsync_WhenKeptEndedAndEnablingCheatDetection_ThrowsCheatDetectionChangeNotAllowed()
        {
            var courseId = Guid.NewGuid();
            var userId = Guid.NewGuid();
            var quizId = Guid.NewGuid();
            SetupUpdateQuizFixture(
                courseId, userId, quizId, DateTime.UtcNow.AddDays(-2), 15, QuizStatus.Ended, enableCheatDetection: false);

            var request = BuildMatchingUpdateRequest(quizId, DateTime.UtcNow.AddDays(-1), 15, enableCheatDetection: true);

            Func<Task> act = async () => await _sut.UpdateQuizAsync(courseId, userId, request, null);

            await act.Should().ThrowAsync<BusinessRuleException>()
                .Where(ex => ex.RuleName == "CheatDetectionChangeNotAllowed");
        }

        [Fact]
        public async Task UpdateQuizAsync_WhenKeptInPast_StaysEnded()
        {
            var courseId = Guid.NewGuid();
            var userId = Guid.NewGuid();
            var quizId = Guid.NewGuid();
            var (_, quiz, _, _, _) = SetupUpdateQuizFixture(
                courseId, userId, quizId, DateTime.UtcNow.AddDays(-2), 15, QuizStatus.Pending);

            var request = BuildMatchingUpdateRequest(quizId, DateTime.UtcNow.AddHours(-3), 30);

            await _sut.UpdateQuizAsync(courseId, userId, request, null);

            quiz.Status.Should().Be(QuizStatus.Ended);
        }

        [Fact]
        public async Task UpdateQuizAsync_WhenHasSubmissionsAndQuestionsUnchanged_ReactivatesWithoutDeletingQuestions()
        {
            var courseId = Guid.NewGuid();
            var userId = Guid.NewGuid();
            var quizId = Guid.NewGuid();
            var (_, quiz, _, questionRepo, optionRepo) = SetupUpdateQuizFixture(
                courseId, userId, quizId, DateTime.UtcNow.AddDays(-1), 15, QuizStatus.Ended, hasSubmissions: true);

            var request = BuildMatchingUpdateRequest(quizId, DateTime.UtcNow.AddHours(1), 25);

            await _sut.UpdateQuizAsync(courseId, userId, request, null);

            quiz.Status.Should().Be(QuizStatus.Pending);
            questionRepo.Verify(r => r.HardDelete(It.IsAny<QuizQuestion>()), Times.Never);
            optionRepo.Verify(r => r.HardDeleteRange(It.IsAny<IEnumerable<QuestionOption>>()), Times.Never);
        }

        [Fact]
        public async Task UpdateQuizAsync_WhenHasSubmissionsAndQuestionsChanged_ThrowsQuizHasSubmissions()
        {
            var courseId = Guid.NewGuid();
            var userId = Guid.NewGuid();
            var quizId = Guid.NewGuid();
            SetupUpdateQuizFixture(
                courseId, userId, quizId, DateTime.UtcNow.AddDays(-1), 15, QuizStatus.Ended, hasSubmissions: true);

            var request = BuildMatchingUpdateRequest(quizId, DateTime.UtcNow.AddHours(1), 25, questionText: "3+3?");

            Func<Task> act = async () => await _sut.UpdateQuizAsync(courseId, userId, request, null);

            await act.Should().ThrowAsync<BusinessRuleException>()
                .Where(ex => ex.RuleName == "QuizHasSubmissions");
        }

        [Fact]
        public async Task UpdateQuizAsync_WhenGradesPublished_ThrowsQuizAlreadyPublished()
        {
            var courseId = Guid.NewGuid();
            var userId = Guid.NewGuid();
            var quizId = Guid.NewGuid();
            SetupUpdateQuizFixture(
                courseId, userId, quizId, DateTime.UtcNow.AddDays(-1), 15, QuizStatus.Ended, isPublished: true);

            var request = BuildMatchingUpdateRequest(quizId, DateTime.UtcNow.AddHours(1), 25);

            Func<Task> act = async () => await _sut.UpdateQuizAsync(courseId, userId, request, null);

            await act.Should().ThrowAsync<BusinessRuleException>()
                .Where(ex => ex.RuleName == "QuizAlreadyPublished");
        }

        #endregion
    }
}
