using System;
using System.Collections.Generic;
using System.IO;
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
using Greyboard.Application.Abstractions.Announcement.DTOs;
using Greyboard.Application.Abstractions.UserManagement.Services;
using Greyboard.Application.Abstractions.UserManagement.DTOs;
using Greyboard.Application.Announcement.Services;
using Greyboard.Application.SharedKernel.Exceptions;
using Greyboard.Domain.Entities.CourseManagement;
using Greyboard.Domain.Entities.CourseManagement.Enums;
using Greyboard.Domain.Entities.Announcement;
using NotificationType = Greyboard.Domain.Entities.Notifications.Enums.NotificationType;
using INotificationService = Greyboard.Application.Abstractions.Notifications.Services.INotificationService;
using AnnouncementEntity = Greyboard.Domain.Entities.Announcement.Announcement;
using Greyboard.Domain.SharedKernel.Specifications;

namespace FCAI.Greyboard.Application.UnitTests.Announcement
{
    public class AnnouncementServiceTests
    {
        private readonly Mock<IUnitOfWork> _unitOfWorkMock;
        private readonly Mock<ICourseEnrollmentRepository> _enrollmentRepositoryMock;
        private readonly Mock<IFileStorageService> _fileStorageServiceMock;
        private readonly Mock<IIdentityService> _identityServiceMock;
        private readonly Mock<IAuditLogger> _auditLoggerMock;
        private readonly Mock<INotificationService> _notificationServiceMock;
        private readonly Mock<ILogger<AnnouncementService>> _loggerMock;
        private readonly AnnouncementService _sut;

        public AnnouncementServiceTests()
        {
            _unitOfWorkMock = new Mock<IUnitOfWork>();
            _enrollmentRepositoryMock = new Mock<ICourseEnrollmentRepository>();
            _fileStorageServiceMock = new Mock<IFileStorageService>();
            _identityServiceMock = new Mock<IIdentityService>();
            _auditLoggerMock = new Mock<IAuditLogger>();
            _notificationServiceMock = new Mock<INotificationService>();
            _loggerMock = new Mock<ILogger<AnnouncementService>>();

            _identityServiceMock.Setup(i => i.GetUserProfileAsync(It.IsAny<Guid>(), It.IsAny<CancellationToken>()))
                .ReturnsAsync(new UserProfileResponse { FirstName = "John", LastName = "Doe" });

            _sut = new AnnouncementService(
                _unitOfWorkMock.Object,
                _enrollmentRepositoryMock.Object,
                _fileStorageServiceMock.Object,
                _identityServiceMock.Object,
                _auditLoggerMock.Object,
                _notificationServiceMock.Object,
                _loggerMock.Object);
        }

        #region CreateAnnouncementAsync Tests

        [Fact]
        public async Task CreateAnnouncementAsync_WhenUserIsStudent_ThrowsForbiddenException()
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

            var request = new CreateAnnouncementRequest { Title = "A1", Content = "Content", IsPinned = false, AllowComments = true };
            Func<Task> act = async () => await _sut.CreateAnnouncementAsync(courseId, userId, request, null);

            await act.Should().ThrowAsync<ForbiddenException>();
        }

        [Fact]
        public async Task CreateAnnouncementAsync_WhenValidRequest_CreatesAnnouncement()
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
                .ReturnsAsync(new List<EnrollmentMemberProjection>());

            var announcementRepoMock = new Mock<IGenericRepository<AnnouncementEntity, Guid>>();
            var mockAnnouncement = AnnouncementEntity.Create(courseId, userId, "A1", "Content", false, true);
            announcementRepoMock.Setup(r => r.AddAsync(It.IsAny<AnnouncementEntity>(), It.IsAny<CancellationToken>())).ReturnsAsync(mockAnnouncement);
            announcementRepoMock.Setup(r => r.GetByIdAsync(It.IsAny<Guid>(), It.IsAny<bool>(), It.IsAny<CancellationToken>(), It.IsAny<Expression<Func<AnnouncementEntity, object>>[]>())).ReturnsAsync(mockAnnouncement);
            
            _unitOfWorkMock.Setup(u => u.Repository<AnnouncementEntity, Guid>()).Returns(announcementRepoMock.Object);

            var request = new CreateAnnouncementRequest { Title = "A1", Content = "Content", IsPinned = false, AllowComments = true };
            var result = await _sut.CreateAnnouncementAsync(courseId, userId, request, null);

            result.Should().NotBeNull();
            result.Title.Should().Be("A1");
            announcementRepoMock.Verify(r => r.AddAsync(It.IsAny<AnnouncementEntity>(), It.IsAny<CancellationToken>()), Times.Once);
            _unitOfWorkMock.Verify(u => u.SaveChangesAsync(It.IsAny<CancellationToken>()), Times.Once);
        }

        #endregion

        #region AddCommentAsync Tests

        [Fact]
        public async Task AddCommentAsync_WhenCommentsDisabled_ThrowsBusinessRuleException()
        {
            var courseId = Guid.NewGuid();
            var userId = Guid.NewGuid();
            var announcementId = Guid.NewGuid();
            var course = Course.Create(Guid.NewGuid(), "Test", "CODE", StudentIdGenerationType.Auto, "TC", "Desc", 100, false, null, CourseVisibility.Public, null, null, null);
            typeof(Course).GetProperty("Id").SetValue(course, courseId);

            var enrollment = CourseEnrollment.Create(courseId, userId);
            enrollment.Accept(Guid.NewGuid());

            var courseRepoMock = new Mock<IGenericRepository<Course, Guid>>();
            courseRepoMock.Setup(r => r.GetByIdAsync(courseId, It.IsAny<CancellationToken>())).ReturnsAsync(course);
            
            _enrollmentRepositoryMock.Setup(r => r.GetEnrollmentAsync(courseId, userId, It.IsAny<CancellationToken>()))
                .ReturnsAsync(enrollment);

            var announcement = AnnouncementEntity.Create(courseId, Guid.NewGuid(), "A1", "C", false, false); // AllowComments = false
            typeof(AnnouncementEntity).GetProperty("Id").SetValue(announcement, announcementId);
            
            var announcementRepoMock = new Mock<IGenericRepository<AnnouncementEntity, Guid>>();
            announcementRepoMock.Setup(r => r.GetByIdForUpdateAsync(announcementId, It.IsAny<CancellationToken>())).ReturnsAsync(announcement);

            _unitOfWorkMock.Setup(u => u.Repository<Course, Guid>()).Returns(courseRepoMock.Object);
            _unitOfWorkMock.Setup(u => u.Repository<AnnouncementEntity, Guid>()).Returns(announcementRepoMock.Object);

            var request = new CreateCommentRequest { Content = "Hello" };
            Func<Task> act = async () => await _sut.AddCommentAsync(courseId, announcementId, userId, request);

            await act.Should().ThrowAsync<BusinessRuleException>().WithMessage("*disabled*");
        }

        [Fact]
        public async Task AddCommentAsync_WhenReplying_NotifiesParentAndAuthorWithoutNotifyingSelf()
        {
            var courseId = Guid.NewGuid();
            var announcementAuthorId = Guid.NewGuid();
            var parentAuthorId = Guid.NewGuid();
            var commenterId = Guid.NewGuid();
            var announcementId = Guid.NewGuid();
            var parentCommentId = Guid.NewGuid();

            var course = Course.Create(announcementAuthorId, "Test", "CODE", StudentIdGenerationType.Auto, "TC", "Desc", 100, false, null, CourseVisibility.Public, null, null, null);
            typeof(Course).GetProperty("Id")!.SetValue(course, courseId);

            var enrollment = CourseEnrollment.Create(courseId, commenterId);
            enrollment.Accept(Guid.NewGuid());
            _enrollmentRepositoryMock.Setup(r => r.GetEnrollmentAsync(courseId, commenterId, It.IsAny<CancellationToken>()))
                .ReturnsAsync(enrollment);

            var announcement = AnnouncementEntity.Create(courseId, announcementAuthorId, "A1", "C", false, true);
            typeof(AnnouncementEntity).GetProperty("Id")!.SetValue(announcement, announcementId);

            var parentComment = AnnouncementComment.Create(announcementId, parentAuthorId, "Parent");
            typeof(AnnouncementComment).GetProperty("Id")!.SetValue(parentComment, parentCommentId);

            var courseRepoMock = new Mock<IGenericRepository<Course, Guid>>();
            courseRepoMock.Setup(r => r.GetByIdAsync(courseId, It.IsAny<CancellationToken>())).ReturnsAsync(course);
            var announcementRepoMock = new Mock<IGenericRepository<AnnouncementEntity, Guid>>();
            announcementRepoMock.Setup(r => r.GetByIdForUpdateAsync(announcementId, It.IsAny<CancellationToken>())).ReturnsAsync(announcement);
            var commentRepoMock = new Mock<IGenericRepository<AnnouncementComment, Guid>>();
            commentRepoMock.Setup(r => r.GetByIdAsync(parentCommentId, It.IsAny<CancellationToken>())).ReturnsAsync(parentComment);

            _unitOfWorkMock.Setup(u => u.Repository<Course, Guid>()).Returns(courseRepoMock.Object);
            _unitOfWorkMock.Setup(u => u.Repository<AnnouncementEntity, Guid>()).Returns(announcementRepoMock.Object);
            _unitOfWorkMock.Setup(u => u.Repository<AnnouncementComment, Guid>()).Returns(commentRepoMock.Object);

            var request = new CreateCommentRequest { Content = "Reply", ParentCommentId = parentCommentId };
            await _sut.AddCommentAsync(courseId, announcementId, commenterId, request);

            _notificationServiceMock.Verify(
                n => n.CreateNotificationForUserAsync(parentAuthorId, courseId, NotificationType.NewAnnouncementComment, It.IsAny<string>(), It.IsAny<string>(), announcementId, It.IsAny<CancellationToken>()),
                Times.Once);
            _notificationServiceMock.Verify(
                n => n.CreateNotificationForUserAsync(announcementAuthorId, courseId, NotificationType.NewAnnouncementComment, It.IsAny<string>(), It.IsAny<string>(), announcementId, It.IsAny<CancellationToken>()),
                Times.Once);
            _notificationServiceMock.Verify(
                n => n.CreateNotificationForUserAsync(commenterId, It.IsAny<Guid>(), It.IsAny<NotificationType>(), It.IsAny<string>(), It.IsAny<string>(), It.IsAny<Guid?>(), It.IsAny<CancellationToken>()),
                Times.Never);
        }

        [Fact]
        public async Task AddCommentAsync_WhenAuthorCommentsOnOwnAnnouncement_DoesNotNotifySelf()
        {
            var courseId = Guid.NewGuid();
            var authorId = Guid.NewGuid();
            var announcementId = Guid.NewGuid();

            var course = Course.Create(authorId, "Test", "CODE", StudentIdGenerationType.Auto, "TC", "Desc", 100, false, null, CourseVisibility.Public, null, null, null);
            typeof(Course).GetProperty("Id")!.SetValue(course, courseId);

            var announcement = AnnouncementEntity.Create(courseId, authorId, "A1", "C", false, true);
            typeof(AnnouncementEntity).GetProperty("Id")!.SetValue(announcement, announcementId);

            var courseRepoMock = new Mock<IGenericRepository<Course, Guid>>();
            courseRepoMock.Setup(r => r.GetByIdAsync(courseId, It.IsAny<CancellationToken>())).ReturnsAsync(course);
            var announcementRepoMock = new Mock<IGenericRepository<AnnouncementEntity, Guid>>();
            announcementRepoMock.Setup(r => r.GetByIdForUpdateAsync(announcementId, It.IsAny<CancellationToken>())).ReturnsAsync(announcement);
            var commentRepoMock = new Mock<IGenericRepository<AnnouncementComment, Guid>>();

            _unitOfWorkMock.Setup(u => u.Repository<Course, Guid>()).Returns(courseRepoMock.Object);
            _unitOfWorkMock.Setup(u => u.Repository<AnnouncementEntity, Guid>()).Returns(announcementRepoMock.Object);
            _unitOfWorkMock.Setup(u => u.Repository<AnnouncementComment, Guid>()).Returns(commentRepoMock.Object);

            var request = new CreateCommentRequest { Content = "Self note" };
            await _sut.AddCommentAsync(courseId, announcementId, authorId, request);

            _notificationServiceMock.Verify(
                n => n.CreateNotificationForUserAsync(It.IsAny<Guid>(), It.IsAny<Guid>(), It.IsAny<NotificationType>(), It.IsAny<string>(), It.IsAny<string>(), It.IsAny<Guid?>(), It.IsAny<CancellationToken>()),
                Times.Never);
        }

        #endregion

        #region UpdateCommentAsync Tests

        [Fact]
        public async Task UpdateCommentAsync_WhenUserIsNotOwner_ThrowsForbiddenException()
        {
            var courseId = Guid.NewGuid();
            var userId = Guid.NewGuid();
            var announcementId = Guid.NewGuid();
            var commentId = Guid.NewGuid();
            var course = Course.Create(Guid.NewGuid(), "Test", "CODE", StudentIdGenerationType.Auto, "TC", "Desc", 100, false, null, CourseVisibility.Public, null, null, null);
            typeof(Course).GetProperty("Id").SetValue(course, courseId);

            var enrollment = CourseEnrollment.Create(courseId, userId);
            enrollment.Accept(Guid.NewGuid());

            var courseRepoMock = new Mock<IGenericRepository<Course, Guid>>();
            courseRepoMock.Setup(r => r.GetByIdAsync(courseId, It.IsAny<CancellationToken>())).ReturnsAsync(course);
            
            _enrollmentRepositoryMock.Setup(r => r.GetEnrollmentAsync(courseId, userId, It.IsAny<CancellationToken>()))
                .ReturnsAsync(enrollment);

            var announcement = AnnouncementEntity.Create(courseId, Guid.NewGuid(), "A1", "C", false, true);
            typeof(AnnouncementEntity).GetProperty("Id").SetValue(announcement, announcementId);
            
            var announcementRepoMock = new Mock<IGenericRepository<AnnouncementEntity, Guid>>();
            announcementRepoMock.Setup(r => r.GetByIdAsync(announcementId, It.IsAny<CancellationToken>())).ReturnsAsync(announcement);

            var comment = AnnouncementComment.Create(announcementId, Guid.NewGuid(), "C1", null); // Owner is someone else
            typeof(AnnouncementComment).GetProperty("Id").SetValue(comment, commentId);

            var commentRepoMock = new Mock<IGenericRepository<AnnouncementComment, Guid>>();
            commentRepoMock.Setup(r => r.GetByIdForUpdateAsync(commentId, It.IsAny<CancellationToken>())).ReturnsAsync(comment);

            _unitOfWorkMock.Setup(u => u.Repository<Course, Guid>()).Returns(courseRepoMock.Object);
            _unitOfWorkMock.Setup(u => u.Repository<AnnouncementEntity, Guid>()).Returns(announcementRepoMock.Object);
            _unitOfWorkMock.Setup(u => u.Repository<AnnouncementComment, Guid>()).Returns(commentRepoMock.Object);

            var request = new UpdateCommentRequest { Content = "New Content" };
            Func<Task> act = async () => await _sut.UpdateCommentAsync(courseId, announcementId, commentId, userId, request);

            await act.Should().ThrowAsync<ForbiddenException>();
        }

        #endregion
    }
}
