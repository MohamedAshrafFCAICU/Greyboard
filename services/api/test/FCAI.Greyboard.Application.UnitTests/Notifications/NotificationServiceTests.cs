using System.Linq.Expressions;
using FCAI.Greyboard.Domain.Repositories;
using FluentAssertions;
using Greyboard.Application.Abstractions.Notifications.DTOs;
using Greyboard.Application.Abstractions.Notifications.Services;
using Greyboard.Application.Notifications.Services;
using Greyboard.Application.SharedKernel.Exceptions;
using Greyboard.Domain.Entities.CourseManagement;
using Greyboard.Domain.Entities.CourseManagement.Enums;
using Greyboard.Domain.Entities.Notifications;
using Greyboard.Domain.Entities.Notifications.Enums;
using Microsoft.Extensions.Logging;
using Moq;
using Xunit;

namespace FCAI.Greyboard.Application.UnitTests.Notifications
{
    public class NotificationServiceTests
    {
        private readonly Mock<IUnitOfWork> _unitOfWorkMock;
        private readonly Mock<INotificationRepository> _notificationRepositoryMock;
        private readonly Mock<ICourseEnrollmentRepository> _enrollmentRepositoryMock;
        private readonly Mock<ILogger<NotificationService>> _loggerMock;
        private readonly Mock<IGenericRepository<Course, Guid>> _courseRepoMock;
        private readonly Mock<IGenericRepository<Notification, Guid>> _notificationGenericRepoMock;
        private readonly NotificationService _sut;

        public NotificationServiceTests()
        {
            _unitOfWorkMock = new Mock<IUnitOfWork>();
            _notificationRepositoryMock = new Mock<INotificationRepository>();
            _enrollmentRepositoryMock = new Mock<ICourseEnrollmentRepository>();
            _loggerMock = new Mock<ILogger<NotificationService>>();

            _courseRepoMock = new Mock<IGenericRepository<Course, Guid>>();
            _notificationGenericRepoMock = new Mock<IGenericRepository<Notification, Guid>>();

            _unitOfWorkMock.Setup(u => u.Repository<Course, Guid>()).Returns(_courseRepoMock.Object);
            _unitOfWorkMock.Setup(u => u.Repository<Notification, Guid>()).Returns(_notificationGenericRepoMock.Object);

            _sut = new NotificationService(
                _unitOfWorkMock.Object,
                _notificationRepositoryMock.Object,
                _enrollmentRepositoryMock.Object,
                _loggerMock.Object);
        }

        #region GetTopNotificationsAsync

        [Fact]
        public async Task GetTopNotificationsAsync_WhenCalled_ReturnsMappedNotifications()
        {
            var userId = Guid.NewGuid();
            var limit = 5;
            var notification = Notification.Create(userId, Guid.NewGuid(), "Course 1", NotificationType.NewAssignment, "T1", "M1", null);
            var notificationsList = new List<Notification> { notification };

            _notificationRepositoryMock.Setup(r => r.GetTopNotificationsAsync(userId, limit, It.IsAny<CancellationToken>()))
                .ReturnsAsync(notificationsList);

            var result = await _sut.GetTopNotificationsAsync(userId, limit);

            result.Should().NotBeNull();
            result.Should().HaveCount(1);
            result.First().Title.Should().Be("T1");
        }

        #endregion

        #region ReadNotificationAsync

        [Fact]
        public async Task ReadNotificationAsync_WhenNotificationNotFound_ThrowsNotFoundException()
        {
            var notificationId = Guid.NewGuid();
            
            _notificationGenericRepoMock.Setup(r => r.GetByIdForUpdateAsync(notificationId, It.IsAny<CancellationToken>()))
                .ReturnsAsync((Notification?)null);

            Func<Task> act = async () => await _sut.ReadNotificationAsync(Guid.NewGuid(), notificationId);

            await act.Should().ThrowAsync<NotFoundException>();
        }

        [Fact]
        public async Task ReadNotificationAsync_WhenUserNotAuthorized_ThrowsForbiddenException()
        {
            var userId = Guid.NewGuid();
            var otherUserId = Guid.NewGuid();
            var notification = Notification.Create(otherUserId, Guid.NewGuid(), "C1", NotificationType.NewAssignment, "T", "M", null);
            var notificationId = Guid.NewGuid();
            typeof(Notification).GetProperty("Id")!.SetValue(notification, notificationId);

            _notificationGenericRepoMock.Setup(r => r.GetByIdForUpdateAsync(notificationId, It.IsAny<CancellationToken>()))
                .ReturnsAsync(notification);

            Func<Task> act = async () => await _sut.ReadNotificationAsync(userId, notificationId);

            await act.Should().ThrowAsync<ForbiddenException>();
        }

        [Fact]
        public async Task ReadNotificationAsync_WhenValid_MarksAsReadAndSaves()
        {
            var userId = Guid.NewGuid();
            var notification = Notification.Create(userId, Guid.NewGuid(), "C1", NotificationType.NewAssignment, "T", "M", null);
            var notificationId = Guid.NewGuid();
            typeof(Notification).GetProperty("Id")!.SetValue(notification, notificationId);

            _notificationGenericRepoMock.Setup(r => r.GetByIdForUpdateAsync(notificationId, It.IsAny<CancellationToken>()))
                .ReturnsAsync(notification);

            await _sut.ReadNotificationAsync(userId, notificationId);

            notification.IsRead.Should().BeTrue();
            _unitOfWorkMock.Verify(u => u.SaveChangesAsync(It.IsAny<CancellationToken>()), Times.Once);
        }

        #endregion

        #region CreateNotificationsForAcceptedStudentsAsync

        [Fact]
        public async Task CreateNotificationsForAcceptedStudentsAsync_WhenCourseNotFound_ThrowsNotFoundException()
        {
            var courseId = Guid.NewGuid();

            _courseRepoMock.Setup(r => r.GetByIdAsync(courseId, It.IsAny<CancellationToken>()))
                .ReturnsAsync((Course?)null);

            Func<Task> act = async () => await _sut.CreateNotificationsForAcceptedStudentsAsync(courseId, NotificationType.NewAssignment, "T", "M");

            await act.Should().ThrowAsync<NotFoundException>();
        }

        [Fact]
        public async Task CreateNotificationsForAcceptedStudentsAsync_WhenNoStudents_DoesNotCreateNotifications()
        {
            var courseId = Guid.NewGuid();
            var course = Course.Create(Guid.NewGuid(), "C1", "C1", StudentIdGenerationType.Auto, "TC", "Desc", 100, false, null, CourseVisibility.Public, null, null, null);

            _courseRepoMock.Setup(r => r.GetByIdAsync(courseId, It.IsAny<CancellationToken>()))
                .ReturnsAsync(course);

            var enrollments = new List<EnrollmentMemberProjection>
            {
                new EnrollmentMemberProjection(Guid.NewGuid(), "F", "L", "E", "pic", "ID", CourseRole.Instructor, DateTime.UtcNow)
            };

            _enrollmentRepositoryMock.Setup(r => r.GetAcceptedEnrollmentsAsync(courseId, It.IsAny<CancellationToken>()))
                .ReturnsAsync(enrollments);

            await _sut.CreateNotificationsForAcceptedStudentsAsync(courseId, NotificationType.NewAssignment, "T", "M");

            _notificationRepositoryMock.Verify(r => r.CreateManyAsync(It.IsAny<IEnumerable<Notification>>(), It.IsAny<CancellationToken>()), Times.Never);
            _unitOfWorkMock.Verify(u => u.SaveChangesAsync(It.IsAny<CancellationToken>()), Times.Never);
        }

        [Fact]
        public async Task CreateNotificationsForAcceptedStudentsAsync_WhenStudentsExist_CreatesNotificationsAndSaves()
        {
            var courseId = Guid.NewGuid();
            var course = Course.Create(Guid.NewGuid(), "C1", "C1", StudentIdGenerationType.Auto, "TC", "Desc", 100, false, null, CourseVisibility.Public, null, null, null);

            _courseRepoMock.Setup(r => r.GetByIdAsync(courseId, It.IsAny<CancellationToken>()))
                .ReturnsAsync(course);

            var enrollments = new List<EnrollmentMemberProjection>
            {
                new EnrollmentMemberProjection(Guid.NewGuid(), "F1", "L1", "E1", "pic1", "ID1", CourseRole.Student, DateTime.UtcNow),
                new EnrollmentMemberProjection(Guid.NewGuid(), "F2", "L2", "E2", "pic2", "ID2", CourseRole.Student, DateTime.UtcNow)
            };

            _enrollmentRepositoryMock.Setup(r => r.GetAcceptedEnrollmentsAsync(courseId, It.IsAny<CancellationToken>()))
                .ReturnsAsync(enrollments);

            await _sut.CreateNotificationsForAcceptedStudentsAsync(courseId, NotificationType.NewAssignment, "T", "M");

            _notificationRepositoryMock.Verify(r => r.CreateManyAsync(It.Is<IEnumerable<Notification>>(n => n.Count() == 2), It.IsAny<CancellationToken>()), Times.Once);
            _unitOfWorkMock.Verify(u => u.SaveChangesAsync(It.IsAny<CancellationToken>()), Times.Once);
        }

        #endregion

        #region CreateNotificationsForInstructorsAsync

        [Fact]
        public async Task CreateNotificationsForInstructorsAsync_WhenInstructorsExist_CreatesNotificationsAndSaves()
        {
            var courseId = Guid.NewGuid();
            var creatorId = Guid.NewGuid();
            var instructorId = Guid.NewGuid();
            var course = Course.Create(creatorId, "C1", "C1", StudentIdGenerationType.Auto, "TC", "Desc", 100, false, null, CourseVisibility.Public, null, null, null);

            _courseRepoMock.Setup(r => r.GetByIdAsync(courseId, It.IsAny<CancellationToken>()))
                .ReturnsAsync(course);

            var enrollments = new List<EnrollmentMemberProjection>
            {
                new EnrollmentMemberProjection(instructorId, "F1", "L1", "E1", "pic1", "ID1", CourseRole.Instructor, DateTime.UtcNow),
                new EnrollmentMemberProjection(creatorId, "F2", "L2", "E2", "pic2", "ID2", CourseRole.Instructor, DateTime.UtcNow) // Same as creator
            };

            _enrollmentRepositoryMock.Setup(r => r.GetAcceptedEnrollmentsAsync(courseId, It.IsAny<CancellationToken>()))
                .ReturnsAsync(enrollments);

            await _sut.CreateNotificationsForInstructorsAsync(courseId, NotificationType.NewAssignment, "T", "M");

            _notificationRepositoryMock.Verify(r => r.CreateManyAsync(It.Is<IEnumerable<Notification>>(n => n.Count() == 2), It.IsAny<CancellationToken>()), Times.Once);
            _unitOfWorkMock.Verify(u => u.SaveChangesAsync(It.IsAny<CancellationToken>()), Times.Once);
        }

        #endregion

        #region CreateNotificationForUserAsync

        [Fact]
        public async Task CreateNotificationForUserAsync_WhenValidRequest_CreatesAndSavesNotification()
        {
            var userId = Guid.NewGuid();
            var courseId = Guid.NewGuid();
            var course = Course.Create(Guid.NewGuid(), "C1", "C1", StudentIdGenerationType.Auto, "TC", "Desc", 100, false, null, CourseVisibility.Public, null, null, null);

            _courseRepoMock.Setup(r => r.GetByIdAsync(courseId, It.IsAny<CancellationToken>()))
                .ReturnsAsync(course);

            await _sut.CreateNotificationForUserAsync(userId, courseId, NotificationType.NewAssignment, "T", "M");

            _notificationGenericRepoMock.Verify(r => r.AddAsync(It.Is<Notification>(n => n.UserId == userId && n.CourseId == courseId), It.IsAny<CancellationToken>()), Times.Once);
            _unitOfWorkMock.Verify(u => u.SaveChangesAsync(It.IsAny<CancellationToken>()), Times.Once);
        }

        #endregion

        #region ReadAllNotificationsAsync

        [Fact]
        public async Task ReadAllNotificationsAsync_WhenValid_MarksAllAsReadAndSaves()
        {
            var userId = Guid.NewGuid();

            await _sut.ReadAllNotificationsAsync(userId);

            _notificationRepositoryMock.Verify(r => r.MarkAllAsReadAsync(userId, It.IsAny<CancellationToken>()), Times.Once);
            _unitOfWorkMock.Verify(u => u.SaveChangesAsync(It.IsAny<CancellationToken>()), Times.Once);
        }

        #endregion

        #region Device Tokens & FCM Push Dispatch

        [Fact]
        public async Task RegisterDeviceTokenAsync_WhenNewToken_AddsAndSavesToken()
        {
            var userId = Guid.NewGuid();
            var tokenRepoMock = new Mock<IGenericRepository<UserDeviceToken, Guid>>();
            tokenRepoMock
                .Setup(r => r.GetAsync(It.IsAny<Expression<Func<UserDeviceToken, bool>>>(), It.IsAny<CancellationToken>()))
                .ReturnsAsync(new List<UserDeviceToken>());
            _unitOfWorkMock.Setup(u => u.Repository<UserDeviceToken, Guid>()).Returns(tokenRepoMock.Object);

            var result = await _sut.RegisterDeviceTokenAsync(userId, new RegisterDeviceTokenRequest
            {
                Token = "fcm_token_abc123",
                Platform = "Android",
                DeviceId = "pixel-9"
            });

            result.Platform.Should().Be("Android");
            result.DeviceId.Should().Be("pixel-9");
            result.IsActive.Should().BeTrue();
            tokenRepoMock.Verify(r => r.AddAsync(It.Is<UserDeviceToken>(t => t.UserId == userId && t.Token == "fcm_token_abc123"), It.IsAny<CancellationToken>()), Times.Once);
            _unitOfWorkMock.Verify(u => u.SaveChangesAsync(It.IsAny<CancellationToken>()), Times.Once);
        }

        [Fact]
        public async Task RegisterDeviceTokenAsync_WhenExistingTokenOnSharedDevice_ReassignsToCurrentUser()
        {
            var oldUserId = Guid.NewGuid();
            var newUserId = Guid.NewGuid();
            var existing = UserDeviceToken.Create(oldUserId, "fcm_shared_token", DevicePlatform.Android, "device-1");
            existing.Deactivate();

            var tokenRepoMock = new Mock<IGenericRepository<UserDeviceToken, Guid>>();
            tokenRepoMock
                .Setup(r => r.GetAsync(It.IsAny<Expression<Func<UserDeviceToken, bool>>>(), It.IsAny<CancellationToken>()))
                .ReturnsAsync(new List<UserDeviceToken> { existing });
            tokenRepoMock
                .Setup(r => r.GetByIdForUpdateAsync(existing.Id, It.IsAny<CancellationToken>()))
                .ReturnsAsync(existing);
            _unitOfWorkMock.Setup(u => u.Repository<UserDeviceToken, Guid>()).Returns(tokenRepoMock.Object);

            var result = await _sut.RegisterDeviceTokenAsync(newUserId, new RegisterDeviceTokenRequest
            {
                Token = "fcm_shared_token",
                Platform = "iOS",
                DeviceId = "iphone-16"
            });

            existing.UserId.Should().Be(newUserId);
            existing.Platform.Should().Be(DevicePlatform.iOS);
            existing.IsActive.Should().BeTrue();
            result.IsActive.Should().BeTrue();
            _unitOfWorkMock.Verify(u => u.SaveChangesAsync(It.IsAny<CancellationToken>()), Times.Once);
        }

        [Fact]
        public async Task UnregisterDeviceTokenAsync_WhenTokenBelongsToUser_DeactivatesToken()
        {
            var userId = Guid.NewGuid();
            var existing = UserDeviceToken.Create(userId, "fcm_logout_token", DevicePlatform.Android);

            var tokenRepoMock = new Mock<IGenericRepository<UserDeviceToken, Guid>>();
            tokenRepoMock
                .Setup(r => r.GetAsync(It.IsAny<Expression<Func<UserDeviceToken, bool>>>(), It.IsAny<CancellationToken>()))
                .ReturnsAsync(new List<UserDeviceToken> { existing });
            tokenRepoMock
                .Setup(r => r.GetByIdForUpdateAsync(existing.Id, It.IsAny<CancellationToken>()))
                .ReturnsAsync(existing);
            _unitOfWorkMock.Setup(u => u.Repository<UserDeviceToken, Guid>()).Returns(tokenRepoMock.Object);

            await _sut.UnregisterDeviceTokenAsync(userId, "fcm_logout_token");

            existing.IsActive.Should().BeFalse();
            _unitOfWorkMock.Verify(u => u.SaveChangesAsync(It.IsAny<CancellationToken>()), Times.Once);
        }

        [Fact]
        public async Task CreateNotificationForUserAsync_DispatchesFcmPushAndDeactivatesStaleTokens()
        {
            var userId = Guid.NewGuid();
            var courseId = Guid.NewGuid();
            var course = Course.Create(Guid.NewGuid(), "OS", "CS302", StudentIdGenerationType.Auto);
            _courseRepoMock.Setup(r => r.GetByIdAsync(courseId, It.IsAny<CancellationToken>())).ReturnsAsync(course);

            var validToken = UserDeviceToken.Create(userId, "valid_token", DevicePlatform.Android);
            var staleToken = UserDeviceToken.Create(userId, "stale_token", DevicePlatform.iOS);

            var tokenRepoMock = new Mock<IGenericRepository<UserDeviceToken, Guid>>();
            tokenRepoMock
                .Setup(r => r.GetAsync(It.IsAny<Expression<Func<UserDeviceToken, bool>>>(), It.IsAny<CancellationToken>()))
                .ReturnsAsync(new List<UserDeviceToken> { validToken, staleToken });
            tokenRepoMock
                .Setup(r => r.GetByIdForUpdateAsync(staleToken.Id, It.IsAny<CancellationToken>()))
                .ReturnsAsync(staleToken);
            _unitOfWorkMock.Setup(u => u.Repository<UserDeviceToken, Guid>()).Returns(tokenRepoMock.Object);

            var pushMock = new Mock<IPushNotificationService>();
            pushMock
                .Setup(p => p.SendToTokensAsync(
                    It.IsAny<IReadOnlyCollection<string>>(),
                    It.IsAny<PushNotificationPayload>(),
                    It.IsAny<CancellationToken>()))
                .ReturnsAsync(new PushSendResult
                {
                    SentCount = 1,
                    FailedCount = 1,
                    InvalidTokens = ["stale_token"]
                });

            var sutWithPush = new NotificationService(
                _unitOfWorkMock.Object,
                _notificationRepositoryMock.Object,
                _enrollmentRepositoryMock.Object,
                _loggerMock.Object,
                pushMock.Object);

            await sutWithPush.CreateNotificationForUserAsync(userId, courseId, NotificationType.NewAnnouncement, "Midterm Update", "Room changed to Hall 3");

            pushMock.Verify(p => p.SendToTokensAsync(
                It.Is<IReadOnlyCollection<string>>(tokens => tokens.Contains("valid_token") && tokens.Contains("stale_token")),
                It.Is<PushNotificationPayload>(pl => pl.CourseId == courseId && pl.Title == "Midterm Update" && pl.Body == "Room changed to Hall 3"),
                It.IsAny<CancellationToken>()), Times.Once);

            staleToken.IsActive.Should().BeFalse();
            validToken.IsActive.Should().BeTrue();
        }

        #endregion
    }
}
