using System;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using System.Linq.Expressions;
using System.Threading;
using System.Threading.Tasks;
using FluentAssertions;
using Moq;
using Xunit;
using FCAI.Greyboard.Application.Abstraction.SharedKernel.Services;
using FCAI.Greyboard.Domain.Repositories;
using Greyboard.Application.Abstractions.Admin.Services;
using Greyboard.Application.Abstractions.Classwork.DTOs;
using Greyboard.Application.Abstractions.UserManagement.Services;
using Greyboard.Application.Abstractions.UserManagement.DTOs;
using Greyboard.Application.Classwork.Services;
using Greyboard.Application.SharedKernel.Exceptions;
using Greyboard.Domain.Entities.CourseManagement;
using Greyboard.Domain.Entities.CourseManagement.Enums;
using Greyboard.Domain.Entities.Admin.Enums;
using FCAI.Greyboard.Domain.Entities.Classwork.Assignment;
using FCAI.Greyboard.Domain.Entities.Classwork.Grade;
using FCAI.Greyboard.Domain.Entities.Classwork.Quiz;
using FCAI.Greyboard.Domain.Entities.Classwork.Grade.Enums;
using INotificationService = Greyboard.Application.Abstractions.Notifications.Services.INotificationService;

namespace FCAI.Greyboard.Application.UnitTests.Classwork
{
    public class GradeServiceTests
    {
        private readonly Mock<IUnitOfWork> _unitOfWorkMock;
        private readonly Mock<ICourseEnrollmentRepository> _enrollmentRepositoryMock;
        private readonly Mock<IGradeRepository> _gradeRepositoryMock;
        private readonly Mock<IIdentityService> _identityServiceMock;
        private readonly Mock<IAuditLogger> _auditLoggerMock;
        private readonly Mock<INotificationService> _notificationServiceMock;
        private readonly GradeService _sut;

        public GradeServiceTests()
        {
            _unitOfWorkMock = new Mock<IUnitOfWork>();
            _enrollmentRepositoryMock = new Mock<ICourseEnrollmentRepository>();
            _gradeRepositoryMock = new Mock<IGradeRepository>();
            _identityServiceMock = new Mock<IIdentityService>();
            _auditLoggerMock = new Mock<IAuditLogger>();
            _notificationServiceMock = new Mock<INotificationService>();

            _identityServiceMock.Setup(i => i.GetUserProfileAsync(It.IsAny<Guid>(), It.IsAny<CancellationToken>()))
                .ReturnsAsync(new UserProfileResponse { FirstName = "John", LastName = "Doe" });

            _sut = new GradeService(
                _unitOfWorkMock.Object,
                _enrollmentRepositoryMock.Object,
                _gradeRepositoryMock.Object,
                _identityServiceMock.Object,
                _auditLoggerMock.Object,
                _notificationServiceMock.Object);
        }

        #region AssignSubmissionGradeAsync Tests

        [Fact]
        public async Task AssignSubmissionGradeAsync_WhenUserIsStudent_ThrowsForbiddenException()
        {
            var courseId = Guid.NewGuid();
            var userId = Guid.NewGuid();
            var assignmentId = Guid.NewGuid();
            var submissionId = Guid.NewGuid();
            
            var course = Course.Create(Guid.NewGuid(), "Test", "CODE", StudentIdGenerationType.Auto, "TC", "Desc", 100, false, null, CourseVisibility.Public, null, null, null);
            typeof(Course).GetProperty("Id").SetValue(course, courseId);

            var courseRepoMock = new Mock<IGenericRepository<Course, Guid>>();
            courseRepoMock.Setup(r => r.GetByIdAsync(courseId, It.IsAny<CancellationToken>())).ReturnsAsync(course);
            _unitOfWorkMock.Setup(u => u.Repository<Course, Guid>()).Returns(courseRepoMock.Object);

            var enrollment = CourseEnrollment.Create(courseId, userId);
            enrollment.Accept(Guid.NewGuid());

            _enrollmentRepositoryMock.Setup(r => r.GetEnrollmentAsync(courseId, userId, It.IsAny<CancellationToken>()))
                .ReturnsAsync(enrollment);

            var request = new AssignSubmissionGradeRequest { Score = 10 };
            Func<Task> act = async () => await _sut.AssignSubmissionGradeAsync(courseId, "assignment", assignmentId, submissionId, userId, request);

            await act.Should().ThrowAsync<ForbiddenException>();
        }

        [Fact]
        public async Task AssignSubmissionGradeAsync_WhenDeadlineNotPassed_AssignsGradeSuccessfully()
        {
            var courseId = Guid.NewGuid();
            var userId = Guid.NewGuid();
            var assignmentId = Guid.NewGuid();
            var submissionId = Guid.NewGuid();
            var studentUserId = Guid.NewGuid();
            
            var course = Course.Create(userId, "Test", "CODE", StudentIdGenerationType.Auto, "TC", "Desc", 100, false, null, CourseVisibility.Public, null, null, null);
            typeof(Course).GetProperty("Id").SetValue(course, courseId);

            var courseRepoMock = new Mock<IGenericRepository<Course, Guid>>();
            courseRepoMock.Setup(r => r.GetByIdAsync(courseId, It.IsAny<CancellationToken>())).ReturnsAsync(course);
            _unitOfWorkMock.Setup(u => u.Repository<Course, Guid>()).Returns(courseRepoMock.Object);

            var assignment = Assignment.Create(courseId, Guid.NewGuid(), "A1", DateTime.UtcNow.AddDays(1), "Desc", false, null, null, false, false, null);
            typeof(Assignment).GetProperty("Id").SetValue(assignment, assignmentId);
            
            var assignmentRepoMock = new Mock<IGenericRepository<Assignment, Guid>>();
            assignmentRepoMock.Setup(r => r.GetByIdAsync(assignmentId, It.IsAny<CancellationToken>())).ReturnsAsync(assignment);
            _unitOfWorkMock.Setup(u => u.Repository<Assignment, Guid>()).Returns(assignmentRepoMock.Object);

            var submission = AssignmentSubmission.Create(assignmentId, studentUserId);
            typeof(AssignmentSubmission).GetProperty("Id").SetValue(submission, submissionId);
            var subRepoMock = new Mock<IGenericRepository<AssignmentSubmission, Guid>>();
            subRepoMock.Setup(r => r.GetByIdAsync(submissionId, It.IsAny<CancellationToken>())).ReturnsAsync(submission);
            _unitOfWorkMock.Setup(u => u.Repository<AssignmentSubmission, Guid>()).Returns(subRepoMock.Object);

            var gradeItem = GradeItem.Create(courseId, "A1", 20m, GradeItemType.Assignment, isPublished: false, assignmentId: assignmentId);
            var gradeItemRepoMock = new Mock<IGenericRepository<GradeItem, Guid>>();
            gradeItemRepoMock
                .Setup(r => r.GetFirstOrDefaultAsync(It.IsAny<Expression<Func<GradeItem, bool>>>(), It.IsAny<CancellationToken>()))
                .ReturnsAsync(gradeItem);
            _unitOfWorkMock.Setup(u => u.Repository<GradeItem, Guid>()).Returns(gradeItemRepoMock.Object);

            var gradeRepoMock = new Mock<IGenericRepository<Grade, Guid>>();
            gradeRepoMock
                .Setup(r => r.GetFirstOrDefaultAsync(It.IsAny<Expression<Func<Grade, bool>>>(), It.IsAny<CancellationToken>()))
                .ReturnsAsync((Grade?)null);
            _unitOfWorkMock.Setup(u => u.Repository<Grade, Guid>()).Returns(gradeRepoMock.Object);

            var request = new AssignSubmissionGradeRequest { Score = 18m };
            await _sut.AssignSubmissionGradeAsync(courseId, "assignment", assignmentId, submissionId, userId, request);

            gradeRepoMock.Verify(r => r.AddAsync(It.Is<Grade>(g => g.Score == 18m && g.GradingStatus == GradingStatus.Graded), It.IsAny<CancellationToken>()), Times.Once);
            _unitOfWorkMock.Verify(u => u.SaveChangesAsync(It.IsAny<CancellationToken>()), Times.Once);
        }

        [Fact]
        public async Task AssignSubmissionGradeAsync_WhenScoreExceedsTotalPoints_ThrowsBusinessRuleException()
        {
            var courseId = Guid.NewGuid();
            var userId = Guid.NewGuid();
            var quizId = Guid.NewGuid();
            var submissionId = Guid.NewGuid();
            
            var course = Course.Create(userId, "Test", "CODE", StudentIdGenerationType.Auto, "TC", "Desc", 100, false, null, CourseVisibility.Public, null, null, null);
            typeof(Course).GetProperty("Id").SetValue(course, courseId);

            var courseRepoMock = new Mock<IGenericRepository<Course, Guid>>();
            courseRepoMock.Setup(r => r.GetByIdAsync(courseId, It.IsAny<CancellationToken>())).ReturnsAsync(course);
            _unitOfWorkMock.Setup(u => u.Repository<Course, Guid>()).Returns(courseRepoMock.Object);

            var quizRepoMock = new Mock<IGenericRepository<Quiz, Guid>>();
            var quiz = Quiz.Create(courseId, Guid.NewGuid(), "Q1", DateTime.UtcNow.AddDays(-1), 10, FCAI.Greyboard.Domain.Entities.Classwork.Quiz.Enums.QuizType.MCQOnly, "Desc", false, false, false, false);
            typeof(Quiz).GetProperty("Id").SetValue(quiz, quizId);
            quizRepoMock.Setup(r => r.GetByIdAsync(quizId, It.IsAny<CancellationToken>())).ReturnsAsync(quiz);
            _unitOfWorkMock.Setup(u => u.Repository<Quiz, Guid>()).Returns(quizRepoMock.Object);

            var submission = QuizSubmission.Create(quizId, Guid.NewGuid());
            typeof(QuizSubmission).GetProperty("Id").SetValue(submission, submissionId);
            var subRepoMock = new Mock<IGenericRepository<QuizSubmission, Guid>>();
            subRepoMock.Setup(r => r.GetByIdAsync(submissionId, It.IsAny<CancellationToken>())).ReturnsAsync(submission);
            _unitOfWorkMock.Setup(u => u.Repository<QuizSubmission, Guid>()).Returns(subRepoMock.Object);

            var gradeItemRepoMock = new Mock<IGenericRepository<GradeItem, Guid>>();
            var gradeItem = GradeItem.Create(courseId, "Q1", 10, GradeItemType.Quiz, false, 1, quizId: quizId);
            gradeItemRepoMock.Setup(r => r.GetFirstOrDefaultAsync(It.IsAny<Expression<Func<GradeItem, bool>>>(), It.IsAny<CancellationToken>())).ReturnsAsync(gradeItem);
            _unitOfWorkMock.Setup(u => u.Repository<GradeItem, Guid>()).Returns(gradeItemRepoMock.Object);

            var request = new AssignSubmissionGradeRequest { Score = 20 }; // Exceeds 10
            Func<Task> act = async () => await _sut.AssignSubmissionGradeAsync(courseId, "quiz", quizId, submissionId, userId, request);

            await act.Should().ThrowAsync<BusinessRuleException>().WithMessage("*exceed*");
        }

        #endregion

        #region PublishGradesAsync Tests

        [Fact]
        public async Task PublishGradesAsync_WhenAssignmentDeadlineNotPassed_ThrowsBusinessRuleException()
        {
            var courseId = Guid.NewGuid();
            var userId = Guid.NewGuid();
            var assignmentId = Guid.NewGuid();
            
            var course = Course.Create(userId, "Test", "CODE", StudentIdGenerationType.Auto, "TC", "Desc", 100, false, null, CourseVisibility.Public, null, null, null);
            typeof(Course).GetProperty("Id").SetValue(course, courseId);

            var courseRepoMock = new Mock<IGenericRepository<Course, Guid>>();
            courseRepoMock.Setup(r => r.GetByIdAsync(courseId, It.IsAny<CancellationToken>())).ReturnsAsync(course);
            _unitOfWorkMock.Setup(u => u.Repository<Course, Guid>()).Returns(courseRepoMock.Object);

            var assignment = Assignment.Create(courseId, Guid.NewGuid(), "A1", DateTime.UtcNow.AddDays(1), "Desc", false, null, null, false, false, null);
            typeof(Assignment).GetProperty("Id").SetValue(assignment, assignmentId);
            
            var assignmentRepoMock = new Mock<IGenericRepository<Assignment, Guid>>();
            assignmentRepoMock.Setup(r => r.GetByIdAsync(assignmentId, It.IsAny<CancellationToken>())).ReturnsAsync(assignment);
            _unitOfWorkMock.Setup(u => u.Repository<Assignment, Guid>()).Returns(assignmentRepoMock.Object);

            Func<Task> act = async () => await _sut.PublishGradesAsync(courseId, "assignment", assignmentId, userId);

            await act.Should().ThrowAsync<BusinessRuleException>().WithMessage("*deadline*");
        }

        [Fact]
        public async Task PublishGradesAsync_WhenAttendanceAlreadyPublished_ThrowsBusinessRuleException()
        {
            var courseId = Guid.NewGuid();
            var userId = Guid.NewGuid();
            var attendanceId = Guid.NewGuid();

            var course = Course.Create(userId, "Test", "CODE", StudentIdGenerationType.Auto, "TC", "Desc", 100, false, null, CourseVisibility.Public, null, null, null);
            typeof(Course).GetProperty("Id")!.SetValue(course, courseId);

            var courseRepoMock = new Mock<IGenericRepository<Course, Guid>>();
            courseRepoMock.Setup(r => r.GetByIdAsync(courseId, It.IsAny<CancellationToken>())).ReturnsAsync(course);
            _unitOfWorkMock.Setup(u => u.Repository<Course, Guid>()).Returns(courseRepoMock.Object);

            var gradeItem = GradeItem.Create(courseId, "Lecture 1", 5m, GradeItemType.Attendance, isPublished: true, attendanceId: attendanceId);
            var gradeItemRepoMock = new Mock<IGenericRepository<GradeItem, Guid>>();
            gradeItemRepoMock
                .Setup(r => r.GetFirstOrDefaultAsync(It.IsAny<Expression<Func<GradeItem, bool>>>(), It.IsAny<CancellationToken>()))
                .ReturnsAsync(gradeItem);
            _unitOfWorkMock.Setup(u => u.Repository<GradeItem, Guid>()).Returns(gradeItemRepoMock.Object);

            Func<Task> act = async () => await _sut.PublishGradesAsync(courseId, "attendance", attendanceId, userId);

            await act.Should().ThrowAsync<BusinessRuleException>()
                .Where(ex => ex.RuleName == "AlreadyPublished");
            _unitOfWorkMock.Verify(u => u.SaveChangesAsync(It.IsAny<CancellationToken>()), Times.Never);
            _notificationServiceMock.Verify(
                n => n.CreateNotificationsForAcceptedStudentsAsync(
                    It.IsAny<Guid>(), It.IsAny<global::Greyboard.Domain.Entities.Notifications.Enums.NotificationType>(), It.IsAny<string>(), It.IsAny<string>(), It.IsAny<Guid?>(), It.IsAny<CancellationToken>()),
                Times.Never);
        }

        #endregion

        #region AssignGradeByStudentAsync Tests

        [Theory]
        [InlineData(true)]
        [InlineData(false)]
        public async Task AssignGradeByStudentAsync_NotifiesStudentOnlyWhenPublished(bool isPublished)
        {
            var courseId = Guid.NewGuid();
            var userId = Guid.NewGuid();
            var gradeItemId = Guid.NewGuid();
            var studentUserId = Guid.NewGuid();

            var course = Course.Create(userId, "Test", "CODE", StudentIdGenerationType.Auto, "TC", "Desc", 100, false, null, CourseVisibility.Public, null, null, null);
            typeof(Course).GetProperty("Id")!.SetValue(course, courseId);
            var courseRepoMock = new Mock<IGenericRepository<Course, Guid>>();
            courseRepoMock.Setup(r => r.GetByIdAsync(courseId, It.IsAny<CancellationToken>())).ReturnsAsync(course);
            _unitOfWorkMock.Setup(u => u.Repository<Course, Guid>()).Returns(courseRepoMock.Object);

            var gradeItem = GradeItem.Create(courseId, "Midterm", 50m, GradeItemType.External, isPublished: isPublished);
            typeof(GradeItem).GetProperty("Id")!.SetValue(gradeItem, gradeItemId);
            var gradeItemRepoMock = new Mock<IGenericRepository<GradeItem, Guid>>();
            gradeItemRepoMock.Setup(r => r.GetByIdAsync(gradeItemId, It.IsAny<CancellationToken>())).ReturnsAsync(gradeItem);
            _unitOfWorkMock.Setup(u => u.Repository<GradeItem, Guid>()).Returns(gradeItemRepoMock.Object);

            var studentEnrollment = CourseEnrollment.Create(courseId, studentUserId);
            studentEnrollment.Accept(userId);
            _enrollmentRepositoryMock.Setup(r => r.GetEnrollmentAsync(courseId, studentUserId, It.IsAny<CancellationToken>()))
                .ReturnsAsync(studentEnrollment);

            var gradeRepoMock = new Mock<IGenericRepository<Grade, Guid>>();
            gradeRepoMock.Setup(r => r.GetFirstOrDefaultAsync(It.IsAny<Expression<Func<Grade, bool>>>(), It.IsAny<CancellationToken>()))
                .ReturnsAsync((Grade?)null);
            _unitOfWorkMock.Setup(u => u.Repository<Grade, Guid>()).Returns(gradeRepoMock.Object);

            await _sut.AssignGradeByStudentAsync(courseId, gradeItemId, studentUserId, userId, new AssignGradeByStudentRequest { Score = 42m });

            _notificationServiceMock.Verify(
                n => n.CreateNotificationForUserAsync(
                    studentUserId,
                    courseId,
                    global::Greyboard.Domain.Entities.Notifications.Enums.NotificationType.GradeUpdated,
                    It.IsAny<string>(),
                    It.IsAny<string>(),
                    gradeItemId,
                    It.IsAny<CancellationToken>()),
                isPublished ? Times.Once : Times.Never);
        }

        #endregion
    }
}
