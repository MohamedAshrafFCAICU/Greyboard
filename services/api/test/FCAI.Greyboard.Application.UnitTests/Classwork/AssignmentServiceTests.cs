using System;
using System.Collections.Generic;
using System.IO;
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
using Greyboard.Application.Abstractions.Classwork.DTOs;
using Greyboard.Application.Abstractions.Calendar.Services;
using Greyboard.Application.Abstractions.UserManagement.Services;
using Greyboard.Application.Abstractions.UserManagement.DTOs;
using Greyboard.Application.Classwork.Services;
using Greyboard.Application.SharedKernel.Exceptions;
using Greyboard.Domain.Entities.CourseManagement;
using Greyboard.Domain.Entities.CourseManagement.Enums;
using Greyboard.Domain.Entities.Admin.Enums;
using FCAI.Greyboard.Domain.Entities.Classwork.Assignment;
using FCAI.Greyboard.Domain.Entities.Classwork.Assignment.Enums;
using FCAI.Greyboard.Domain.Entities.Classwork.Grade;
using FCAI.Greyboard.Domain.Entities.Classwork.Grade.Enums;
using INotificationService = Greyboard.Application.Abstractions.Notifications.Services.INotificationService;

namespace FCAI.Greyboard.Application.UnitTests.Classwork
{
    public class AssignmentServiceTests
    {
        private readonly Mock<IUnitOfWork> _unitOfWorkMock;
        private readonly Mock<ICourseEnrollmentRepository> _enrollmentRepositoryMock;
        private readonly Mock<IFileStorageService> _fileStorageServiceMock;
        private readonly Mock<ICourseCalendarService> _calendarServiceMock;
        private readonly Mock<IIdentityService> _identityServiceMock;
        private readonly Mock<IAuditLogger> _auditLoggerMock;
        private readonly Mock<INotificationService> _notificationServiceMock;
        private readonly Mock<IGradeRepository> _gradeRepositoryMock;
        private readonly Mock<ILogger<AssignmentService>> _loggerMock;
        private readonly AssignmentService _sut;

        public AssignmentServiceTests()
        {
            _unitOfWorkMock = new Mock<IUnitOfWork>();
            _enrollmentRepositoryMock = new Mock<ICourseEnrollmentRepository>();
            _fileStorageServiceMock = new Mock<IFileStorageService>();
            _calendarServiceMock = new Mock<ICourseCalendarService>();
            _identityServiceMock = new Mock<IIdentityService>();
            _auditLoggerMock = new Mock<IAuditLogger>();
            _notificationServiceMock = new Mock<INotificationService>();
            _gradeRepositoryMock = new Mock<IGradeRepository>();
            _loggerMock = new Mock<ILogger<AssignmentService>>();

            _identityServiceMock.Setup(i => i.GetUserProfileAsync(It.IsAny<Guid>(), It.IsAny<CancellationToken>()))
                .ReturnsAsync(new UserProfileResponse { FirstName = "John", LastName = "Doe" });

            _sut = new AssignmentService(
                _unitOfWorkMock.Object,
                _enrollmentRepositoryMock.Object,
                _fileStorageServiceMock.Object,
                _identityServiceMock.Object,
                _auditLoggerMock.Object,
                _loggerMock.Object,
                _gradeRepositoryMock.Object,
                _calendarServiceMock.Object,
                _notificationServiceMock.Object);
        }

        #region CreateAssignmentAsync Tests

        [Fact]
        public async Task CreateAssignmentAsync_WhenUserIsStudent_ThrowsForbiddenException()
        {
            var courseId = Guid.NewGuid();
            var userId = Guid.NewGuid();
            var course = Course.Create(Guid.NewGuid(), "Test", "CODE", StudentIdGenerationType.Auto, "TC", "Desc", 100, false, null, CourseVisibility.Public, null, null, null);
            typeof(Course).GetProperty("Id").SetValue(course, courseId);

            var courseRepoMock = new Mock<IGenericRepository<Course, Guid>>();
            courseRepoMock.Setup(r => r.GetByIdAsync(courseId, It.IsAny<CancellationToken>()))
                .ReturnsAsync(course);
            _unitOfWorkMock.Setup(u => u.Repository<Course, Guid>()).Returns(courseRepoMock.Object);

            var enrollment = CourseEnrollment.Create(courseId, userId);
            enrollment.Accept(Guid.NewGuid());

            _enrollmentRepositoryMock.Setup(r => r.GetEnrollmentAsync(courseId, userId, It.IsAny<CancellationToken>()))
                .ReturnsAsync(enrollment);

            var request = new CreateAssignmentRequest { Title = "A1", DueDate = DateTime.UtcNow.AddDays(1) };
            Func<Task> act = async () => await _sut.CreateAssignmentAsync(courseId, userId, request, new List<(Stream, string, string?)>());

            await act.Should().ThrowAsync<ForbiddenException>();
        }

        [Fact]
        public async Task CreateAssignmentAsync_WhenValidRequest_CreatesAssignmentAndGradeItem()
        {
            var courseId = Guid.NewGuid();
            var userId = Guid.NewGuid();
            var course = Course.Create(userId, "Test", "CODE", StudentIdGenerationType.Auto, "TC", "Desc", 100, false, null, CourseVisibility.Public, null, null, null);
            typeof(Course).GetProperty("Id").SetValue(course, courseId);

            var courseRepoMock = new Mock<IGenericRepository<Course, Guid>>();
            courseRepoMock.Setup(r => r.GetByIdAsync(courseId, It.IsAny<CancellationToken>()))
                .ReturnsAsync(course);
            _unitOfWorkMock.Setup(u => u.Repository<Course, Guid>()).Returns(courseRepoMock.Object);

            var assignmentRepoMock = new Mock<IGenericRepository<Assignment, Guid>>();
            assignmentRepoMock.Setup(r => r.GetByIdAsync(It.IsAny<Guid>(), false, It.IsAny<CancellationToken>(), It.IsAny<Expression<Func<Assignment, object>>[]>()))
                .ReturnsAsync((Guid id, bool _, CancellationToken __, Expression<Func<Assignment, object>>[] ___) => 
                {
                    var a = Assignment.Create(courseId, userId, "A1", DateTime.UtcNow.AddDays(1), "Desc", false, null, null, false, false, null);
                    typeof(Assignment).GetProperty("Id").SetValue(a, id);
                    return a;
                });
            _unitOfWorkMock.Setup(u => u.Repository<Assignment, Guid>()).Returns(assignmentRepoMock.Object);

            var gradeItemRepoMock = new Mock<IGenericRepository<GradeItem, Guid>>();
            _unitOfWorkMock.Setup(u => u.Repository<GradeItem, Guid>()).Returns(gradeItemRepoMock.Object);

            _gradeRepositoryMock.Setup(g => g.GetMaxOrderIndexAsync(courseId, It.IsAny<CancellationToken>())).ReturnsAsync(1);

            var request = new CreateAssignmentRequest { Title = "A1", DueDate = DateTime.UtcNow.AddDays(1), MaxPoints = 10 };
            var result = await _sut.CreateAssignmentAsync(courseId, userId, request, new List<(Stream, string, string?)>());

            result.Should().NotBeNull();
            result.Title.Should().Be("A1");
            
            assignmentRepoMock.Verify(r => r.AddAsync(It.IsAny<Assignment>(), It.IsAny<CancellationToken>()), Times.Once);
            gradeItemRepoMock.Verify(r => r.AddAsync(It.IsAny<GradeItem>(), It.IsAny<CancellationToken>()), Times.Once);
            _unitOfWorkMock.Verify(u => u.SaveChangesAsync(It.IsAny<CancellationToken>()), Times.Once);
            _calendarServiceMock.Verify(c => c.SyncAssignmentEventAsync(courseId, userId, It.IsAny<Guid>(), "A1", request.DueDate, It.IsAny<CancellationToken>()), Times.Once);
        }

        #endregion

        #region SubmitAssignmentAsync Tests

        [Fact]
        public async Task SubmitAssignmentAsync_WhenUserIsInstructor_ThrowsForbiddenException()
        {
            var courseId = Guid.NewGuid();
            var userId = Guid.NewGuid();
            var assignmentId = Guid.NewGuid();
            var course = Course.Create(userId, "Test", "CODE", StudentIdGenerationType.Auto, "TC", "Desc", 100, false, null, CourseVisibility.Public, null, null, null);
            typeof(Course).GetProperty("Id").SetValue(course, courseId);

            var courseRepoMock = new Mock<IGenericRepository<Course, Guid>>();
            courseRepoMock.Setup(r => r.GetByIdAsync(courseId, It.IsAny<CancellationToken>()))
                .ReturnsAsync(course);
            _unitOfWorkMock.Setup(u => u.Repository<Course, Guid>()).Returns(courseRepoMock.Object);

            Func<Task> act = async () => await _sut.SubmitAssignmentAsync(courseId, assignmentId, userId, new List<(Stream, string, string?)>());

            await act.Should().ThrowAsync<ForbiddenException>();
        }

        [Fact]
        public async Task SubmitAssignmentAsync_WhenAlreadySubmitted_ThrowsBusinessRuleException()
        {
            var courseId = Guid.NewGuid();
            var userId = Guid.NewGuid();
            var assignmentId = Guid.NewGuid();
            var course = Course.Create(Guid.NewGuid(), "Test", "CODE", StudentIdGenerationType.Auto, "TC", "Desc", 100, false, null, CourseVisibility.Public, null, null, null);
            typeof(Course).GetProperty("Id").SetValue(course, courseId);

            var enrollment = CourseEnrollment.Create(courseId, userId);
            enrollment.Accept(Guid.NewGuid());

            var courseRepoMock = new Mock<IGenericRepository<Course, Guid>>();
            courseRepoMock.Setup(r => r.GetByIdAsync(courseId, It.IsAny<CancellationToken>())).ReturnsAsync(course);
            
            _enrollmentRepositoryMock.Setup(r => r.GetEnrollmentAsync(courseId, userId, It.IsAny<CancellationToken>()))
                .ReturnsAsync(enrollment);

            var assignment = Assignment.Create(courseId, Guid.NewGuid(), "A1", DateTime.UtcNow.AddDays(1), "Desc", false, null, null, false, false, null);
            typeof(Assignment).GetProperty("Id").SetValue(assignment, assignmentId);
            
            var assignmentRepoMock = new Mock<IGenericRepository<Assignment, Guid>>();
            assignmentRepoMock.Setup(r => r.GetByIdAsync(assignmentId, It.IsAny<CancellationToken>())).ReturnsAsync(assignment);

            var existingSubmission = AssignmentSubmission.Create(assignmentId, userId);
            var subRepoMock = new Mock<IGenericRepository<AssignmentSubmission, Guid>>();
            subRepoMock.Setup(r => r.GetAsync(It.IsAny<Expression<Func<AssignmentSubmission, bool>>>(), It.IsAny<CancellationToken>()))
                .ReturnsAsync(new List<AssignmentSubmission> { existingSubmission });

            _unitOfWorkMock.Setup(u => u.Repository<Course, Guid>()).Returns(courseRepoMock.Object);
            _unitOfWorkMock.Setup(u => u.Repository<Assignment, Guid>()).Returns(assignmentRepoMock.Object);
            _unitOfWorkMock.Setup(u => u.Repository<AssignmentSubmission, Guid>()).Returns(subRepoMock.Object);

            Func<Task> act = async () => await _sut.SubmitAssignmentAsync(courseId, assignmentId, userId, new List<(Stream, string, string?)>());

            await act.Should().ThrowAsync<BusinessRuleException>().WithMessage("*already submitted*");
        }

        [Fact]
        public async Task SubmitAssignmentAsync_WhenPastDeadline_ThrowsBusinessRuleException()
        {
            var courseId = Guid.NewGuid();
            var userId = Guid.NewGuid();
            var assignmentId = Guid.NewGuid();
            var course = Course.Create(Guid.NewGuid(), "Test", "CODE", StudentIdGenerationType.Auto, "TC", "Desc", 100, false, null, CourseVisibility.Public, null, null, null);
            typeof(Course).GetProperty("Id").SetValue(course, courseId);

            var enrollment = CourseEnrollment.Create(courseId, userId);
            enrollment.Accept(Guid.NewGuid());

            var courseRepoMock = new Mock<IGenericRepository<Course, Guid>>();
            courseRepoMock.Setup(r => r.GetByIdAsync(courseId, It.IsAny<CancellationToken>())).ReturnsAsync(course);
            
            _enrollmentRepositoryMock.Setup(r => r.GetEnrollmentAsync(courseId, userId, It.IsAny<CancellationToken>()))
                .ReturnsAsync(enrollment);

            var assignment = Assignment.Create(courseId, Guid.NewGuid(), "A1", DateTime.UtcNow.AddDays(-1), "Desc", false, null, null, false, false, null);
            typeof(Assignment).GetProperty("Id").SetValue(assignment, assignmentId);
            
            var assignmentRepoMock = new Mock<IGenericRepository<Assignment, Guid>>();
            assignmentRepoMock.Setup(r => r.GetByIdAsync(assignmentId, It.IsAny<CancellationToken>())).ReturnsAsync(assignment);

            var subRepoMock = new Mock<IGenericRepository<AssignmentSubmission, Guid>>();
            subRepoMock.Setup(r => r.GetAsync(It.IsAny<Expression<Func<AssignmentSubmission, bool>>>(), It.IsAny<CancellationToken>()))
                .ReturnsAsync(new List<AssignmentSubmission>());

            _unitOfWorkMock.Setup(u => u.Repository<Course, Guid>()).Returns(courseRepoMock.Object);
            _unitOfWorkMock.Setup(u => u.Repository<Assignment, Guid>()).Returns(assignmentRepoMock.Object);
            _unitOfWorkMock.Setup(u => u.Repository<AssignmentSubmission, Guid>()).Returns(subRepoMock.Object);

            Func<Task> act = async () => await _sut.SubmitAssignmentAsync(courseId, assignmentId, userId, new List<(Stream, string, string?)>());

            await act.Should().ThrowAsync<BusinessRuleException>().WithMessage("*passed*");
        }

        [Fact]
        public async Task GetAllAssignmentsAndDetail_ProjectsIsPublishedFromActiveGradeItem()
        {
            var courseId = Guid.NewGuid();
            var userId = Guid.NewGuid();
            var a1Id = Guid.NewGuid();
            var a2Id = Guid.NewGuid();

            var course = Course.Create(userId, "Test", "CODE", StudentIdGenerationType.Auto, "TC", "Desc", 100, false, null, CourseVisibility.Public, null, null, null);
            typeof(Course).GetProperty("Id").SetValue(course, courseId);

            var courseRepoMock = new Mock<IGenericRepository<Course, Guid>>();
            courseRepoMock.Setup(r => r.GetByIdAsync(courseId, It.IsAny<CancellationToken>())).ReturnsAsync(course);

            var a1 = Assignment.Create(courseId, userId, "Published Assignment", DateTime.UtcNow.AddDays(-1), "Desc", false, null, null, false, false, null);
            typeof(Assignment).GetProperty("Id").SetValue(a1, a1Id);
            var a2 = Assignment.Create(courseId, userId, "Unpublished Assignment", DateTime.UtcNow.AddDays(1), "Desc", false, null, null, false, false, null);
            typeof(Assignment).GetProperty("Id").SetValue(a2, a2Id);

            var assignmentRepoMock = new Mock<IGenericRepository<Assignment, Guid>>();
            assignmentRepoMock
                .Setup(r => r.GetAsync(It.IsAny<Expression<Func<Assignment, bool>>>(), It.IsAny<CancellationToken>(), It.IsAny<Expression<Func<Assignment, object>>[]>()))
                .ReturnsAsync(new List<Assignment> { a1, a2 });
            assignmentRepoMock
                .Setup(r => r.GetByIdAsync(a1Id, false, It.IsAny<CancellationToken>(), It.IsAny<Expression<Func<Assignment, object>>[]>()))
                .ReturnsAsync(a1);

            var gi1 = GradeItem.Create(courseId, "Published Assignment", 25m, GradeItemType.Assignment, isPublished: true, assignmentId: a1Id);
            var gi2 = GradeItem.Create(courseId, "Unpublished Assignment", 15m, GradeItemType.Assignment, isPublished: false, assignmentId: a2Id);

            var gradeItemRepoMock = new Mock<IGenericRepository<GradeItem, Guid>>();
            gradeItemRepoMock
                .Setup(r => r.GetAsync(It.IsAny<Expression<Func<GradeItem, bool>>>(), It.IsAny<CancellationToken>()))
                .ReturnsAsync(new List<GradeItem> { gi1, gi2 });
            gradeItemRepoMock
                .Setup(r => r.GetFirstOrDefaultAsync(It.IsAny<Expression<Func<GradeItem, bool>>>(), It.IsAny<CancellationToken>()))
                .ReturnsAsync(gi1);

            _unitOfWorkMock.Setup(u => u.Repository<Course, Guid>()).Returns(courseRepoMock.Object);
            _unitOfWorkMock.Setup(u => u.Repository<Assignment, Guid>()).Returns(assignmentRepoMock.Object);
            _unitOfWorkMock.Setup(u => u.Repository<GradeItem, Guid>()).Returns(gradeItemRepoMock.Object);

            var list = await _sut.GetAllAssignmentsAsync(courseId, userId);
            list.Should().HaveCount(2);
            list.Single(x => x.Id == a1Id).IsPublished.Should().BeTrue();
            list.Single(x => x.Id == a2Id).IsPublished.Should().BeFalse();

            var detail = await _sut.GetAssignmentByIdAsync(courseId, a1Id, userId);
            detail.IsPublished.Should().BeTrue();
            detail.MaxPoints.Should().Be(25m);
        }

        #endregion
    }
}
