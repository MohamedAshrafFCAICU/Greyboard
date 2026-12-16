using System;
using System.Collections.Generic;
using System.Threading;
using System.Threading.Tasks;
using FluentAssertions;
using Microsoft.Extensions.Logging;
using Moq;
using Xunit;
using FCAI.Greyboard.Domain.Repositories;
using Greyboard.Application.Abstractions.Admin.Services;
using Greyboard.Application.Abstractions.LiveSessions.DTOs;
using Greyboard.Application.Abstractions.LiveSessions.Services;
using Greyboard.Application.Abstractions.UserManagement.DTOs;
using Greyboard.Application.Abstractions.UserManagement.Services;
using Greyboard.Application.LiveSessions.Services;
using Greyboard.Application.SharedKernel.Exceptions;
using Greyboard.Domain.Entities.CourseManagement;
using Greyboard.Domain.Entities.CourseManagement.Enums;
using Greyboard.Domain.Entities.LiveSessions;
using Greyboard.Domain.Entities.LiveSessions.Enums;
using Greyboard.Domain.Entities.Notifications.Enums;
using INotificationService = Greyboard.Application.Abstractions.Notifications.Services.INotificationService;

namespace FCAI.Greyboard.Application.UnitTests.LiveSessions
{
    public class LiveSessionServiceTests
    {
        private readonly Mock<IUnitOfWork> _unitOfWorkMock;
        private readonly Mock<ICourseEnrollmentRepository> _enrollmentRepositoryMock;
        private readonly Mock<IIdentityService> _identityServiceMock;
        private readonly Mock<IJitsiTokenProvider> _jitsiTokenProviderMock;
        private readonly Mock<INotificationService> _notificationServiceMock;
        private readonly Mock<IAuditLogger> _auditLoggerMock;
        private readonly Mock<ILogger<LiveSessionService>> _loggerMock;
        private readonly LiveSessionService _sut;

        public LiveSessionServiceTests()
        {
            _unitOfWorkMock = new Mock<IUnitOfWork>();
            _enrollmentRepositoryMock = new Mock<ICourseEnrollmentRepository>();
            _identityServiceMock = new Mock<IIdentityService>();
            _jitsiTokenProviderMock = new Mock<IJitsiTokenProvider>();
            _notificationServiceMock = new Mock<INotificationService>();
            _auditLoggerMock = new Mock<IAuditLogger>();
            _loggerMock = new Mock<ILogger<LiveSessionService>>();

            _identityServiceMock
                .Setup(i => i.GetUserProfileAsync(It.IsAny<Guid>(), It.IsAny<CancellationToken>()))
                .ReturnsAsync(new UserProfileResponse
                {
                    FirstName = "Sara",
                    LastName = "Ali",
                    Email = "sara@fcai.edu.eg"
                });

            _jitsiTokenProviderMock.Setup(p => p.GetJitsiDomain()).Returns("meet.jit.si");
            _jitsiTokenProviderMock.Setup(p => p.FormatRoomName(It.IsAny<string>())).Returns<string>(r => r);
            _jitsiTokenProviderMock
                .Setup(p => p.GenerateJwtIfConfigured(It.IsAny<Guid>(), It.IsAny<string>(), It.IsAny<string>(), It.IsAny<string>(), It.IsAny<bool>(), It.IsAny<bool>()))
                .Returns((string?)null);

            _sut = new LiveSessionService(
                _unitOfWorkMock.Object,
                _enrollmentRepositoryMock.Object,
                _identityServiceMock.Object,
                _jitsiTokenProviderMock.Object,
                _notificationServiceMock.Object,
                _auditLoggerMock.Object,
                _loggerMock.Object);
        }

        private (Guid CourseId, Course Course) SetupCourse(Guid creatorId)
        {
            var courseId = Guid.NewGuid();
            var course = Course.Create(
                creatorId, "Algorithms", "CS301", StudentIdGenerationType.Auto,
                "CS", "Algorithms course", 100, false, null, CourseVisibility.Public, null, null, null);
            typeof(Course).GetProperty("Id")!.SetValue(course, courseId);

            var courseRepoMock = new Mock<IGenericRepository<Course, Guid>>();
            courseRepoMock.Setup(r => r.GetByIdAsync(courseId, It.IsAny<CancellationToken>())).ReturnsAsync(course);
            _unitOfWorkMock.Setup(u => u.Repository<Course, Guid>()).Returns(courseRepoMock.Object);

            return (courseId, course);
        }

        private CourseEnrollment SetupStudentEnrollment(Guid courseId, Guid studentId, string studentCode = "20220123")
        {
            var enrollment = CourseEnrollment.Create(courseId, studentId, studentCode);
            enrollment.Accept(Guid.NewGuid());
            _enrollmentRepositoryMock
                .Setup(r => r.GetEnrollmentAsync(courseId, studentId, It.IsAny<CancellationToken>()))
                .ReturnsAsync(enrollment);
            return enrollment;
        }

        [Fact]
        public async Task CreateSessionAsync_WhenStudent_ThrowsForbiddenException()
        {
            var creatorId = Guid.NewGuid();
            var studentId = Guid.NewGuid();
            var (courseId, _) = SetupCourse(creatorId);
            SetupStudentEnrollment(courseId, studentId);

            var request = new CreateLiveSessionRequest { Title = "Lecture 1", IsStrictProtected = true };

            Func<Task> act = () => _sut.CreateSessionAsync(courseId, studentId, request);

            await act.Should().ThrowAsync<ForbiddenException>();
        }

        [Fact]
        public async Task JoinSessionAsync_WhenStrictProtectedAndStudentUsesWeb_ThrowsForbiddenAndLogsViolation()
        {
            var creatorId = Guid.NewGuid();
            var studentId = Guid.NewGuid();
            var (courseId, _) = SetupCourse(creatorId);
            SetupStudentEnrollment(courseId, studentId);

            var session = LiveSession.Create(
                courseId, creatorId, "Protected Lecture", "greyboard-room-1",
                null, null, isStrictProtected: true, enableWatermark: true, startImmediately: true);
            var sessionId = Guid.NewGuid();
            typeof(LiveSession).GetProperty("Id")!.SetValue(session, sessionId);

            var sessionRepoMock = new Mock<IGenericRepository<LiveSession, Guid>>();
            sessionRepoMock.Setup(r => r.GetByIdForUpdateAsync(sessionId, It.IsAny<CancellationToken>())).ReturnsAsync(session);
            _unitOfWorkMock.Setup(u => u.Repository<LiveSession, Guid>()).Returns(sessionRepoMock.Object);

            var violationRepoMock = new Mock<IGenericRepository<LiveSessionViolation, Guid>>();
            _unitOfWorkMock.Setup(u => u.Repository<LiveSessionViolation, Guid>()).Returns(violationRepoMock.Object);

            Func<Task> act = () => _sut.JoinSessionAsync(
                courseId, studentId, sessionId,
                new JoinLiveSessionRequest { ClientPlatform = "Web" },
                clientHeader: "Web");

            await act.Should().ThrowAsync<ForbiddenException>()
                .WithMessage("*Strict Anti-Recording Mode*");

            violationRepoMock.Verify(
                r => r.AddAsync(
                    It.Is<LiveSessionViolation>(v => v.ViolationType == LiveSessionViolationType.UnauthorizedClient && v.UserId == studentId),
                    It.IsAny<CancellationToken>()),
                Times.Once);
            _unitOfWorkMock.Verify(u => u.SaveChangesAsync(It.IsAny<CancellationToken>()), Times.Once);
        }

        [Theory]
        [InlineData("ElectronDesktop")]
        [InlineData("FlutterAndroid")]
        [InlineData("FlutteriOS")]
        public async Task JoinSessionAsync_WhenStrictProtectedAndStudentUsesProtectedClient_ReturnsWatermarkedJoinPayload(string platform)
        {
            var creatorId = Guid.NewGuid();
            var studentId = Guid.NewGuid();
            var (courseId, _) = SetupCourse(creatorId);
            SetupStudentEnrollment(courseId, studentId, "20229999");

            var session = LiveSession.Create(
                courseId, creatorId, "Protected Lecture", "greyboard-room-2",
                null, null, isStrictProtected: true, enableWatermark: true, startImmediately: true);
            var sessionId = Guid.NewGuid();
            typeof(LiveSession).GetProperty("Id")!.SetValue(session, sessionId);

            var sessionRepoMock = new Mock<IGenericRepository<LiveSession, Guid>>();
            sessionRepoMock.Setup(r => r.GetByIdForUpdateAsync(sessionId, It.IsAny<CancellationToken>())).ReturnsAsync(session);
            _unitOfWorkMock.Setup(u => u.Repository<LiveSession, Guid>()).Returns(sessionRepoMock.Object);

            var result = await _sut.JoinSessionAsync(
                courseId, studentId, sessionId,
                new JoinLiveSessionRequest { ClientPlatform = platform },
                clientHeader: platform);

            result.IsModerator.Should().BeFalse();
            result.IsStrictProtected.Should().BeTrue();
            result.EnableWatermark.Should().BeTrue();
            result.AllowStudentRecording.Should().BeFalse();
            result.WatermarkText.Should().Contain("Sara Ali").And.Contain("20229999").And.Contain("sara@fcai.edu.eg");
        }

        [Fact]
        public async Task JoinSessionAsync_WhenInstructorJoinsScheduledSession_AutoStartsAndGrantsModerator()
        {
            var creatorId = Guid.NewGuid();
            var (courseId, _) = SetupCourse(creatorId);

            var session = LiveSession.Create(
                courseId, creatorId, "Scheduled Lecture", "greyboard-room-3",
                null, DateTime.UtcNow.AddMinutes(10), isStrictProtected: true, enableWatermark: true, startImmediately: false);
            var sessionId = Guid.NewGuid();
            typeof(LiveSession).GetProperty("Id")!.SetValue(session, sessionId);

            var sessionRepoMock = new Mock<IGenericRepository<LiveSession, Guid>>();
            sessionRepoMock.Setup(r => r.GetByIdForUpdateAsync(sessionId, It.IsAny<CancellationToken>())).ReturnsAsync(session);
            _unitOfWorkMock.Setup(u => u.Repository<LiveSession, Guid>()).Returns(sessionRepoMock.Object);

            var result = await _sut.JoinSessionAsync(
                courseId, creatorId, sessionId,
                new JoinLiveSessionRequest { ClientPlatform = "Web" },
                clientHeader: "Web");

            session.Status.Should().Be(LiveSessionStatus.Live);
            result.IsModerator.Should().BeTrue();
            result.EnableWatermark.Should().BeFalse();
            result.AllowStudentRecording.Should().BeTrue();
            _unitOfWorkMock.Verify(u => u.SaveChangesAsync(It.IsAny<CancellationToken>()), Times.Once);
        }

        [Fact]
        public async Task ReportViolationAsync_WhenStudentReportsObs_PersistsViolationAndNotifiesInstructors()
        {
            var creatorId = Guid.NewGuid();
            var studentId = Guid.NewGuid();
            var (courseId, _) = SetupCourse(creatorId);
            SetupStudentEnrollment(courseId, studentId);

            var session = LiveSession.Create(
                courseId, creatorId, "Lecture 2", "greyboard-room-4",
                null, null, isStrictProtected: true, enableWatermark: true, startImmediately: true);
            var sessionId = Guid.NewGuid();
            typeof(LiveSession).GetProperty("Id")!.SetValue(session, sessionId);

            var sessionRepoMock = new Mock<IGenericRepository<LiveSession, Guid>>();
            sessionRepoMock.Setup(r => r.GetByIdAsync(sessionId, It.IsAny<CancellationToken>())).ReturnsAsync(session);
            _unitOfWorkMock.Setup(u => u.Repository<LiveSession, Guid>()).Returns(sessionRepoMock.Object);

            var violationRepoMock = new Mock<IGenericRepository<LiveSessionViolation, Guid>>();
            _unitOfWorkMock.Setup(u => u.Repository<LiveSessionViolation, Guid>()).Returns(violationRepoMock.Object);

            await _sut.ReportViolationAsync(
                courseId, studentId, sessionId,
                new ReportLiveSessionViolationRequest
                {
                    ViolationType = "ScreenRecorderDetected",
                    Details = "Detected running process: obs64.exe",
                    ClientPlatform = "ElectronDesktop"
                });

            violationRepoMock.Verify(
                r => r.AddAsync(
                    It.Is<LiveSessionViolation>(v =>
                        v.ViolationType == LiveSessionViolationType.ScreenRecorderDetected &&
                        v.ClientPlatform == "ElectronDesktop" &&
                        v.Details.Contains("obs64.exe")),
                    It.IsAny<CancellationToken>()),
                Times.Once);

            _notificationServiceMock.Verify(
                n => n.CreateNotificationsForInstructorsAsync(
                    courseId,
                    NotificationType.NewAnnouncement,
                    It.Is<string>(t => t.Contains("Lecture 2")),
                    It.Is<string>(m => m.Contains("obs64.exe")),
                    null,
                    It.IsAny<CancellationToken>()),
                Times.Once);
        }
    }
}
