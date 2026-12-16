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
using FCAI.Greyboard.Domain.Repositories;
using Greyboard.Application.Abstractions.Admin.Services;
using Greyboard.Application.Abstractions.CourseManagement.DTOs;
using Greyboard.Application.Abstractions.UserManagement.Services;
using Greyboard.Application.Abstractions.UserManagement.DTOs;
using Greyboard.Application.CourseManagement.Services;
using Greyboard.Application.SharedKernel.Exceptions;
using Greyboard.Domain.Entities.CourseManagement;
using Greyboard.Domain.Entities.CourseManagement.Enums;
using Greyboard.Domain.Entities.Admin.Enums;
using Greyboard.Domain.Entities.Notifications.Enums;
using INotificationService = Greyboard.Application.Abstractions.Notifications.Services.INotificationService;

namespace FCAI.Greyboard.Application.UnitTests.CourseManagement
{
    public class EnrollmentServiceTests
    {
        private readonly Mock<IUnitOfWork> _unitOfWorkMock;
        private readonly Mock<ICourseEnrollmentRepository> _enrollmentRepositoryMock;
        private readonly Mock<IIdentityService> _identityServiceMock;
        private readonly Mock<IAuditLogger> _auditLoggerMock;
        private readonly Mock<INotificationService> _notificationServiceMock;
        private readonly Mock<ILogger<EnrollmentService>> _loggerMock;
        private readonly EnrollmentService _sut;

        public EnrollmentServiceTests()
        {
            _unitOfWorkMock = new Mock<IUnitOfWork>();
            _enrollmentRepositoryMock = new Mock<ICourseEnrollmentRepository>();
            _identityServiceMock = new Mock<IIdentityService>();
            _auditLoggerMock = new Mock<IAuditLogger>();
            _notificationServiceMock = new Mock<INotificationService>();
            _loggerMock = new Mock<ILogger<EnrollmentService>>();

            _unitOfWorkMock.Setup(u => u.ExecuteInTransactionAsync(It.IsAny<Func<CancellationToken, Task>>(), It.IsAny<CancellationToken>()))
                .Returns<Func<CancellationToken, Task>, CancellationToken>((func, ct) => func(ct));

            _unitOfWorkMock.Setup(u => u.ExecuteInTransactionAsync(It.IsAny<Func<CancellationToken, Task<RespondToEnrollmentsBulkResponse>>>(), It.IsAny<CancellationToken>()))
                .Returns<Func<CancellationToken, Task<RespondToEnrollmentsBulkResponse>>, CancellationToken>((func, ct) => func(ct));

            _identityServiceMock.Setup(i => i.GetUserProfileAsync(It.IsAny<Guid>(), It.IsAny<CancellationToken>()))
                .ReturnsAsync(new UserProfileResponse { FirstName = "John", LastName = "Doe" });

            _sut = new EnrollmentService(
                _unitOfWorkMock.Object,
                _enrollmentRepositoryMock.Object,
                _identityServiceMock.Object,
                _auditLoggerMock.Object,
                _notificationServiceMock.Object,
                _loggerMock.Object);
        }

        #region GetCourseEnrollmentsAsync Tests

        [Fact]
        public async Task GetCourseEnrollmentsAsync_WhenCourseDoesNotExist_ThrowsNotFoundException()
        {
            var courseRepoMock = new Mock<IGenericRepository<Course, Guid>>();
            courseRepoMock.Setup(r => r.GetByIdAsync(It.IsAny<Guid>(), It.IsAny<CancellationToken>()))
                .ReturnsAsync((Course)null);
            _unitOfWorkMock.Setup(u => u.Repository<Course, Guid>()).Returns(courseRepoMock.Object);

            Func<Task> act = async () => await _sut.GetCourseEnrollmentsAsync(Guid.NewGuid(), Guid.NewGuid());

            await act.Should().ThrowAsync<NotFoundException>();
        }

        [Fact]
        public async Task GetCourseEnrollmentsAsync_WhenUserIsNotEnrolled_ThrowsForbiddenException()
        {
            var courseId = Guid.NewGuid();
            var userId = Guid.NewGuid();
            var course = Course.Create(Guid.NewGuid(), "Test", "CODE", StudentIdGenerationType.Auto, "TC", "Desc", 100, false, null, CourseVisibility.Public, null, null, null);
            typeof(Course).GetProperty("Id").SetValue(course, courseId);

            var courseRepoMock = new Mock<IGenericRepository<Course, Guid>>();
            courseRepoMock.Setup(r => r.GetByIdAsync(courseId, It.IsAny<CancellationToken>()))
                .ReturnsAsync(course);
            _unitOfWorkMock.Setup(u => u.Repository<Course, Guid>()).Returns(courseRepoMock.Object);

            _enrollmentRepositoryMock.Setup(r => r.GetEnrollmentAsync(courseId, userId, It.IsAny<CancellationToken>()))
                .ReturnsAsync((CourseEnrollment)null);

            Func<Task> act = async () => await _sut.GetCourseEnrollmentsAsync(courseId, userId);

            await act.Should().ThrowAsync<ForbiddenException>();
        }

        [Fact]
        public async Task GetCourseEnrollmentsAsync_WhenUserIsCreator_ReturnsEnrollments()
        {
            var courseId = Guid.NewGuid();
            var userId = Guid.NewGuid();
            var course = Course.Create(userId, "Test", "CODE", StudentIdGenerationType.Auto, "TC", "Desc", 100, false, null, CourseVisibility.Public, null, null, null);
            typeof(Course).GetProperty("Id").SetValue(course, courseId);

            var courseRepoMock = new Mock<IGenericRepository<Course, Guid>>();
            courseRepoMock.Setup(r => r.GetByIdAsync(courseId, It.IsAny<CancellationToken>()))
                .ReturnsAsync(course);
            _unitOfWorkMock.Setup(u => u.Repository<Course, Guid>()).Returns(courseRepoMock.Object);

            _enrollmentRepositoryMock.Setup(r => r.GetAcceptedEnrollmentsAsync(courseId, It.IsAny<CancellationToken>()))
                .ReturnsAsync(new List<EnrollmentMemberProjection> 
                { 
                    new EnrollmentMemberProjection(Guid.NewGuid(), "Alice", "Smith", "alice@test.com", null, null, CourseRole.Student, DateTime.UtcNow) 
                });

            var result = await _sut.GetCourseEnrollmentsAsync(courseId, userId);

            result.Should().NotBeNull();
            result.Enrollments.Should().HaveCount(1);
            result.Enrollments.First().FirstName.Should().Be("Alice");
        }

        #endregion

        #region GetWaitingListAsync Tests

        [Fact]
        public async Task GetWaitingListAsync_WhenWaitlistDisabled_ThrowsBusinessRuleException()
        {
            var courseId = Guid.NewGuid();
            var userId = Guid.NewGuid();
            var course = Course.Create(userId, "Test", "CODE", StudentIdGenerationType.Auto, "TC", "Desc", 100, false, null, CourseVisibility.Public, null, null, null);
            typeof(Course).GetProperty("Id").SetValue(course, courseId);

            var courseRepoMock = new Mock<IGenericRepository<Course, Guid>>();
            courseRepoMock.Setup(r => r.GetByIdAsync(courseId, It.IsAny<CancellationToken>()))
                .ReturnsAsync(course);
            _unitOfWorkMock.Setup(u => u.Repository<Course, Guid>()).Returns(courseRepoMock.Object);

            Func<Task> act = async () => await _sut.GetWaitingListAsync(courseId, userId);

            await act.Should().ThrowAsync<BusinessRuleException>().WithMessage("*not enabled*");
        }

        [Fact]
        public async Task GetWaitingListAsync_WhenValidRequest_ReturnsPendingEnrollments()
        {
            var courseId = Guid.NewGuid();
            var userId = Guid.NewGuid();
            var course = Course.Create(userId, "Test", "CODE", StudentIdGenerationType.Auto, "TC", "Desc", 100, true, null, CourseVisibility.Public, null, null, null);
            typeof(Course).GetProperty("Id").SetValue(course, courseId);

            var courseRepoMock = new Mock<IGenericRepository<Course, Guid>>();
            courseRepoMock.Setup(r => r.GetByIdAsync(courseId, It.IsAny<CancellationToken>()))
                .ReturnsAsync(course);
            _unitOfWorkMock.Setup(u => u.Repository<Course, Guid>()).Returns(courseRepoMock.Object);

            _enrollmentRepositoryMock.Setup(r => r.GetPendingEnrollmentsAsync(courseId, It.IsAny<CancellationToken>()))
                .ReturnsAsync(new List<PendingEnrollmentProjection> 
                { 
                    new PendingEnrollmentProjection(Guid.NewGuid(), "Bob", "Jones", "bob@test.com", null, null, DateTime.UtcNow) 
                });

            var result = await _sut.GetWaitingListAsync(courseId, userId);

            result.Should().NotBeNull();
            result.PendingRequests.Should().HaveCount(1);
            result.PendingRequests.First().FirstName.Should().Be("Bob");
        }

        #endregion

        #region RespondToEnrollmentAsync Tests

        [Fact]
        public async Task RespondToEnrollmentAsync_WhenEnrollmentNotPending_ThrowsBusinessRuleException()
        {
            var courseId = Guid.NewGuid();
            var userId = Guid.NewGuid();
            var targetUserId = Guid.NewGuid();
            var course = Course.Create(userId, "Test", "CODE", StudentIdGenerationType.Auto, "TC", "Desc", 100, true, null, CourseVisibility.Public, null, null, null);
            typeof(Course).GetProperty("Id").SetValue(course, courseId);

            var courseRepoMock = new Mock<IGenericRepository<Course, Guid>>();
            courseRepoMock.Setup(r => r.GetByIdForUpdateAsync(courseId, It.IsAny<CancellationToken>()))
                .ReturnsAsync(course);
            _unitOfWorkMock.Setup(u => u.Repository<Course, Guid>()).Returns(courseRepoMock.Object);

            var targetEnrollment = CourseEnrollment.Create(courseId, targetUserId);
            targetEnrollment.Accept(userId);

            _enrollmentRepositoryMock.Setup(r => r.GetEnrollmentForUpdateAsync(courseId, targetUserId, It.IsAny<CancellationToken>()))
                .ReturnsAsync(targetEnrollment);

            var request = new RespondToEnrollmentRequest { EnrollmentUserId = targetUserId, Response = EnrollmentResponse.Accept };
            Func<Task> act = async () => await _sut.RespondToEnrollmentAsync(courseId, userId, request);

            await act.Should().ThrowAsync<BusinessRuleException>().WithMessage("*already*");
        }

        [Fact]
        public async Task RespondToEnrollmentAsync_WhenAcceptingAndCourseIsFull_ThrowsBusinessRuleException()
        {
            var courseId = Guid.NewGuid();
            var userId = Guid.NewGuid();
            var targetUserId = Guid.NewGuid();
            var course = Course.Create(userId, "Test", "CODE", StudentIdGenerationType.Auto, "TC", "Desc", 1, true, null, CourseVisibility.Public, null, null, null);
            typeof(Course).GetProperty("Id").SetValue(course, courseId);
            course.IncrementEnrollmentCount();

            var courseRepoMock = new Mock<IGenericRepository<Course, Guid>>();
            courseRepoMock.Setup(r => r.GetByIdForUpdateAsync(courseId, It.IsAny<CancellationToken>()))
                .ReturnsAsync(course);
            _unitOfWorkMock.Setup(u => u.Repository<Course, Guid>()).Returns(courseRepoMock.Object);

            var targetEnrollment = CourseEnrollment.Create(courseId, targetUserId);

            _enrollmentRepositoryMock.Setup(r => r.GetEnrollmentForUpdateAsync(courseId, targetUserId, It.IsAny<CancellationToken>()))
                .ReturnsAsync(targetEnrollment);

            var request = new RespondToEnrollmentRequest { EnrollmentUserId = targetUserId, Response = EnrollmentResponse.Accept };
            Func<Task> act = async () => await _sut.RespondToEnrollmentAsync(courseId, userId, request);

            await act.Should().ThrowAsync<BusinessRuleException>().WithMessage("*maximum number of students*");
        }

        [Fact]
        public async Task RespondToEnrollmentAsync_WhenAccepting_UpdatesEnrollmentAndLogs()
        {
            var courseId = Guid.NewGuid();
            var userId = Guid.NewGuid();
            var targetUserId = Guid.NewGuid();
            var course = Course.Create(userId, "Test", "CODE", StudentIdGenerationType.Auto, "TC", "Desc", 100, true, null, CourseVisibility.Public, null, null, null);
            typeof(Course).GetProperty("Id").SetValue(course, courseId);

            var courseRepoMock = new Mock<IGenericRepository<Course, Guid>>();
            courseRepoMock.Setup(r => r.GetByIdForUpdateAsync(courseId, It.IsAny<CancellationToken>()))
                .ReturnsAsync(course);
            _unitOfWorkMock.Setup(u => u.Repository<Course, Guid>()).Returns(courseRepoMock.Object);

            var targetEnrollment = CourseEnrollment.Create(courseId, targetUserId);

            _enrollmentRepositoryMock.Setup(r => r.GetEnrollmentForUpdateAsync(courseId, targetUserId, It.IsAny<CancellationToken>()))
                .ReturnsAsync(targetEnrollment);

            var request = new RespondToEnrollmentRequest { EnrollmentUserId = targetUserId, Response = EnrollmentResponse.Accept };
            await _sut.RespondToEnrollmentAsync(courseId, userId, request);

            targetEnrollment.EnrollmentStatus.Should().Be(EnrollmentStatus.Accepted);
            _notificationServiceMock.Verify(n => n.CreateNotificationForUserAsync(targetUserId, courseId, NotificationType.AcceptedInCourse, It.IsAny<string>(), It.IsAny<string>(), null, It.IsAny<CancellationToken>()), Times.Once);
            _unitOfWorkMock.Verify(u => u.SaveChangesAsync(It.IsAny<CancellationToken>()), Times.Once);
        }

        #endregion

        #region RespondToEnrollmentsBulkAsync Tests

        [Fact]
        public async Task RespondToEnrollmentsBulkAsync_WhenNotAllEnrollmentsFound_ThrowsNotFoundException()
        {
            var courseId = Guid.NewGuid();
            var userId = Guid.NewGuid();
            var course = Course.Create(userId, "Test", "CODE", StudentIdGenerationType.Auto, "TC", "Desc", 100, true, null, CourseVisibility.Public, null, null, null);
            typeof(Course).GetProperty("Id").SetValue(course, courseId);

            var courseRepoMock = new Mock<IGenericRepository<Course, Guid>>();
            courseRepoMock.Setup(r => r.GetByIdForUpdateAsync(courseId, It.IsAny<CancellationToken>()))
                .ReturnsAsync(course);
            _unitOfWorkMock.Setup(u => u.Repository<Course, Guid>()).Returns(courseRepoMock.Object);

            _enrollmentRepositoryMock.Setup(r => r.GetEnrollmentsByUserIdsForUpdateAsync(courseId, It.IsAny<List<Guid>>(), It.IsAny<CancellationToken>()))
                .ReturnsAsync(new List<CourseEnrollment>());

            var request = new RespondToEnrollmentsBulkRequest { EnrollmentUserIds = new List<Guid> { Guid.NewGuid() }, Response = EnrollmentResponse.Accept };
            Func<Task> act = async () => await _sut.RespondToEnrollmentsBulkAsync(courseId, userId, request);

            await act.Should().ThrowAsync<NotFoundException>();
        }

        [Fact]
        public async Task RespondToEnrollmentsBulkAsync_WhenCapacityReached_PartiallyAcceptsAndRejectsRest()
        {
            var courseId = Guid.NewGuid();
            var userId = Guid.NewGuid();
            var user1 = Guid.NewGuid();
            var user2 = Guid.NewGuid();
            var course = Course.Create(userId, "Test", "CODE", StudentIdGenerationType.Auto, "TC", "Desc", 1, true, null, CourseVisibility.Public, null, null, null);
            typeof(Course).GetProperty("Id").SetValue(course, courseId);

            var courseRepoMock = new Mock<IGenericRepository<Course, Guid>>();
            courseRepoMock.Setup(r => r.GetByIdForUpdateAsync(courseId, It.IsAny<CancellationToken>()))
                .ReturnsAsync(course);
            _unitOfWorkMock.Setup(u => u.Repository<Course, Guid>()).Returns(courseRepoMock.Object);

            var enr1 = CourseEnrollment.Create(courseId, user1);
            var enr2 = CourseEnrollment.Create(courseId, user2);

            _enrollmentRepositoryMock.Setup(r => r.GetEnrollmentsByUserIdsForUpdateAsync(courseId, It.IsAny<List<Guid>>(), It.IsAny<CancellationToken>()))
                .ReturnsAsync(new List<CourseEnrollment> { enr1, enr2 });

            var request = new RespondToEnrollmentsBulkRequest { EnrollmentUserIds = new List<Guid> { user1, user2 }, Response = EnrollmentResponse.Accept };
            var result = await _sut.RespondToEnrollmentsBulkAsync(courseId, userId, request);

            result.AcceptedCount.Should().Be(1);
            result.RejectedDueToCapacityCount.Should().Be(1);
            enr1.EnrollmentStatus.Should().Be(EnrollmentStatus.Accepted);
            enr2.EnrollmentStatus.Should().Be(EnrollmentStatus.Rejected);
            _notificationServiceMock.Verify(
                n => n.CreateNotificationForUserAsync(user1, courseId, NotificationType.AcceptedInCourse, It.IsAny<string>(), It.IsAny<string>(), null, It.IsAny<CancellationToken>()),
                Times.Once);
            _notificationServiceMock.Verify(
                n => n.CreateNotificationForUserAsync(user2, courseId, NotificationType.AcceptedInCourse, It.IsAny<string>(), It.IsAny<string>(), null, It.IsAny<CancellationToken>()),
                Times.Never);
        }

        #endregion

        #region ManageEnrollmentAsync Tests

        [Fact]
        public async Task ManageEnrollmentAsync_WhenAssigningInstructorAsNonCreator_ThrowsForbiddenException()
        {
            var courseId = Guid.NewGuid();
            var userId = Guid.NewGuid();
            var targetUserId = Guid.NewGuid();
            var course = Course.Create(Guid.NewGuid(), "Test", "CODE", StudentIdGenerationType.Auto, "TC", "Desc", 100, true, null, CourseVisibility.Public, null, null, null);
            typeof(Course).GetProperty("Id").SetValue(course, courseId);

            var courseRepoMock = new Mock<IGenericRepository<Course, Guid>>();
            courseRepoMock.Setup(r => r.GetByIdForUpdateAsync(courseId, It.IsAny<CancellationToken>()))
                .ReturnsAsync(course);
            _unitOfWorkMock.Setup(u => u.Repository<Course, Guid>()).Returns(courseRepoMock.Object);

            var requesterEnr = CourseEnrollment.Create(courseId, userId);
            requesterEnr.Accept(Guid.NewGuid());
            requesterEnr.PromoteToInstructor();

            _enrollmentRepositoryMock.Setup(r => r.GetEnrollmentAsync(courseId, userId, It.IsAny<CancellationToken>()))
                .ReturnsAsync(requesterEnr);

            var targetEnr = CourseEnrollment.Create(courseId, targetUserId);
            targetEnr.Accept(Guid.NewGuid());

            _enrollmentRepositoryMock.Setup(r => r.GetEnrollmentForUpdateAsync(courseId, targetUserId, It.IsAny<CancellationToken>()))
                .ReturnsAsync(targetEnr);

            var request = new ManageEnrollmentRequest { EnrollmentUserId = targetUserId, Action = EnrollmentAction.AssignInstructor };
            Func<Task> act = async () => await _sut.ManageEnrollmentAsync(courseId, userId, request);

            await act.Should().ThrowAsync<ForbiddenException>();
        }

        [Fact]
        public async Task ManageEnrollmentAsync_WhenRemovingUser_MarksAsDeleted()
        {
            var courseId = Guid.NewGuid();
            var userId = Guid.NewGuid();
            var targetUserId = Guid.NewGuid();
            var course = Course.Create(userId, "Test", "CODE", StudentIdGenerationType.Auto, "TC", "Desc", 100, true, null, CourseVisibility.Public, null, null, null);
            typeof(Course).GetProperty("Id").SetValue(course, courseId);

            var courseRepoMock = new Mock<IGenericRepository<Course, Guid>>();
            courseRepoMock.Setup(r => r.GetByIdForUpdateAsync(courseId, It.IsAny<CancellationToken>()))
                .ReturnsAsync(course);
            _unitOfWorkMock.Setup(u => u.Repository<Course, Guid>()).Returns(courseRepoMock.Object);

            var targetEnr = CourseEnrollment.Create(courseId, targetUserId);
            targetEnr.Accept(Guid.NewGuid());

            _enrollmentRepositoryMock.Setup(r => r.GetEnrollmentForUpdateAsync(courseId, targetUserId, It.IsAny<CancellationToken>()))
                .ReturnsAsync(targetEnr);

            var request = new ManageEnrollmentRequest { EnrollmentUserId = targetUserId, Action = EnrollmentAction.Remove };
            await _sut.ManageEnrollmentAsync(courseId, userId, request);

            targetEnr.IsDeleted.Should().BeTrue();
            _unitOfWorkMock.Verify(u => u.SaveChangesAsync(It.IsAny<CancellationToken>()), Times.Once);
        }

        [Fact]
        public async Task ResetStudentDeviceAsync_WhenCreator_ClearsBoundDevice()
        {
            var courseId = Guid.NewGuid();
            var creatorId = Guid.NewGuid();
            var studentUserId = Guid.NewGuid();
            var course = Course.Create(creatorId, "Test", "CODE", StudentIdGenerationType.Auto, restrictToSingleDevice: true);
            typeof(Course).GetProperty("Id")!.SetValue(course, courseId);

            var courseRepoMock = new Mock<IGenericRepository<Course, Guid>>();
            courseRepoMock.Setup(r => r.GetByIdAsync(courseId, It.IsAny<CancellationToken>())).ReturnsAsync(course);
            _unitOfWorkMock.Setup(u => u.Repository<Course, Guid>()).Returns(courseRepoMock.Object);

            var studentEnrollment = CourseEnrollment.Create(courseId, studentUserId);
            studentEnrollment.Accept(creatorId);
            studentEnrollment.BindDevice("web-device-1", "Chrome on Windows", "Web");

            _enrollmentRepositoryMock.Setup(r => r.GetEnrollmentForUpdateAsync(courseId, studentUserId, It.IsAny<CancellationToken>()))
                .ReturnsAsync(studentEnrollment);

            await _sut.ResetStudentDeviceAsync(courseId, creatorId, studentUserId);

            studentEnrollment.BoundDeviceId.Should().BeNull();
            studentEnrollment.BoundDeviceName.Should().BeNull();
            studentEnrollment.DeviceBoundAt.Should().BeNull();
            _unitOfWorkMock.Verify(u => u.SaveChangesAsync(It.IsAny<CancellationToken>()), Times.Once);
        }

        #endregion
    }
}
