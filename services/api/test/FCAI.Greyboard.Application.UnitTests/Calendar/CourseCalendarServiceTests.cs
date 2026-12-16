using System.Linq.Expressions;
using FCAI.Greyboard.Domain.Repositories;
using FluentAssertions;
using Greyboard.Application.Abstractions.Calendar.DTOs;
using INotificationService = Greyboard.Application.Abstractions.Notifications.Services.INotificationService;
using Greyboard.Application.Calendar.Services;
using Greyboard.Application.SharedKernel.Exceptions;
using Greyboard.Domain.Entities.Calendar;
using Greyboard.Domain.Entities.Calendar.Enums;
using Greyboard.Domain.Entities.CourseManagement;
using Greyboard.Domain.Entities.CourseManagement.Enums;
using NotificationType = Greyboard.Domain.Entities.Notifications.Enums.NotificationType;
using Microsoft.Extensions.Logging;
using Moq;
using Xunit;

namespace FCAI.Greyboard.Application.UnitTests.Calendar
{
    public class CourseCalendarServiceTests
    {
        private readonly Mock<IUnitOfWork> _unitOfWorkMock;
        private readonly Mock<ICourseEnrollmentRepository> _enrollmentRepositoryMock;
        private readonly Mock<INotificationService> _notificationServiceMock;
        private readonly Mock<ILogger<CourseCalendarService>> _loggerMock;
        private readonly Mock<IGenericRepository<Course, Guid>> _courseRepoMock;
        private readonly Mock<IGenericRepository<CalendarEvent, Guid>> _calendarEventRepoMock;
        private readonly CourseCalendarService _sut;

        public CourseCalendarServiceTests()
        {
            _unitOfWorkMock = new Mock<IUnitOfWork>();
            _enrollmentRepositoryMock = new Mock<ICourseEnrollmentRepository>();
            _notificationServiceMock = new Mock<INotificationService>();
            _loggerMock = new Mock<ILogger<CourseCalendarService>>();

            _courseRepoMock = new Mock<IGenericRepository<Course, Guid>>();
            _calendarEventRepoMock = new Mock<IGenericRepository<CalendarEvent, Guid>>();

            _unitOfWorkMock.Setup(u => u.Repository<Course, Guid>()).Returns(_courseRepoMock.Object);
            _unitOfWorkMock.Setup(u => u.Repository<CalendarEvent, Guid>()).Returns(_calendarEventRepoMock.Object);

            _sut = new CourseCalendarService(
                _unitOfWorkMock.Object,
                _enrollmentRepositoryMock.Object,
                _notificationServiceMock.Object,
                _loggerMock.Object);
        }

        #region CreateEventAsync

        [Fact]
        public async Task CreateEventAsync_WhenUserNotInstructor_ThrowsForbiddenException()
        {
            var courseId = Guid.NewGuid();
            var userId = Guid.NewGuid();
            var course = Course.Create(Guid.NewGuid(), "C1", "C1", StudentIdGenerationType.Auto, "TC", "Desc", 100, false, null, CourseVisibility.Public, null, null, null);

            _courseRepoMock.Setup(r => r.GetByIdAsync(courseId, It.IsAny<CancellationToken>()))
                .ReturnsAsync(course);

            _enrollmentRepositoryMock.Setup(r => r.GetEnrollmentAsync(courseId, userId, It.IsAny<CancellationToken>()))
                .ReturnsAsync(CourseEnrollment.Create(courseId, userId, "ID"));

            var request = new CreateCourseCalendarEventRequest { Title = "T", StartDateTime = DateTime.UtcNow, EndDateTime = DateTime.UtcNow.AddHours(1) };

            Func<Task> act = async () => await _sut.CreateEventAsync(courseId, userId, request);

            await act.Should().ThrowAsync<ForbiddenException>();
        }

        [Fact]
        public async Task CreateEventAsync_WhenValidNonRecurring_CreatesSingleEvent()
        {
            var courseId = Guid.NewGuid();
            var userId = Guid.NewGuid();
            var course = Course.Create(userId, "C1", "C1", StudentIdGenerationType.Auto, "TC", "Desc", 100, false, null, CourseVisibility.Public, null, null, null);

            _courseRepoMock.Setup(r => r.GetByIdAsync(courseId, It.IsAny<CancellationToken>()))
                .ReturnsAsync(course);

            var request = new CreateCourseCalendarEventRequest { Title = "T", StartDateTime = DateTime.UtcNow, EndDateTime = DateTime.UtcNow.AddHours(1), EventType = CalendarEventType.Lecture };

            var result = await _sut.CreateEventAsync(courseId, userId, request);

            result.Should().NotBeNull();
            result.Should().HaveCount(1);
            result.First().Title.Should().Be("T");
            _calendarEventRepoMock.Verify(r => r.AddAsync(It.IsAny<CalendarEvent>(), It.IsAny<CancellationToken>()), Times.Once);
            _unitOfWorkMock.Verify(u => u.SaveChangesAsync(It.IsAny<CancellationToken>()), Times.Once);
            _notificationServiceMock.Verify(
                n => n.CreateNotificationsForAcceptedStudentsAsync(
                    courseId,
                    NotificationType.NewCalendarEvent,
                    It.IsAny<string>(),
                    It.IsAny<string>(),
                    It.IsAny<Guid?>(),
                    It.IsAny<CancellationToken>()),
                Times.Once);
        }

        #endregion

        #region UpdateEventAsync

        [Fact]
        public async Task UpdateEventAsync_WhenAutoGenerated_ThrowsBusinessRuleException()
        {
            var courseId = Guid.NewGuid();
            var userId = Guid.NewGuid();
            var eventId = Guid.NewGuid();
            var course = Course.Create(userId, "C1", "C1", StudentIdGenerationType.Auto, "TC", "Desc", 100, false, null, CourseVisibility.Public, null, null, null);

            _courseRepoMock.Setup(r => r.GetByIdAsync(courseId, It.IsAny<CancellationToken>()))
                .ReturnsAsync(course);

            var calendarEvent = CalendarEvent.CreateFromQuiz(courseId, userId, Guid.NewGuid(), "Quiz", DateTime.UtcNow, 60);

            _calendarEventRepoMock.Setup(r => r.GetByIdForUpdateAsync(eventId, It.IsAny<CancellationToken>()))
                .ReturnsAsync(calendarEvent);

            var request = new UpdateCourseCalendarEventRequest { Title = "T", StartDateTime = DateTime.UtcNow, EndDateTime = DateTime.UtcNow.AddHours(1) };

            Func<Task> act = async () => await _sut.UpdateEventAsync(courseId, eventId, userId, request);

            await act.Should().ThrowAsync<BusinessRuleException>().WithMessage("*cannot be edited manually*");
        }

        [Fact]
        public async Task UpdateEventAsync_WhenValid_UpdatesAndSaves()
        {
            var courseId = Guid.NewGuid();
            var userId = Guid.NewGuid();
            var eventId = Guid.NewGuid();
            var course = Course.Create(userId, "C1", "C1", StudentIdGenerationType.Auto, "TC", "Desc", 100, false, null, CourseVisibility.Public, null, null, null);

            _courseRepoMock.Setup(r => r.GetByIdAsync(courseId, It.IsAny<CancellationToken>()))
                .ReturnsAsync(course);

            var calendarEvent = CalendarEvent.Create(courseId, userId, "Old Title", DateTime.UtcNow, DateTime.UtcNow.AddHours(1), CalendarEventType.Lecture, null);
            typeof(CalendarEvent).GetProperty("Id")!.SetValue(calendarEvent, eventId);

            _calendarEventRepoMock.Setup(r => r.GetByIdForUpdateAsync(eventId, It.IsAny<CancellationToken>()))
                .ReturnsAsync(calendarEvent);

            var request = new UpdateCourseCalendarEventRequest { Title = "New Title", StartDateTime = DateTime.UtcNow, EndDateTime = DateTime.UtcNow.AddHours(2) };

            var result = await _sut.UpdateEventAsync(courseId, eventId, userId, request);

            result.Should().NotBeNull();
            result.Title.Should().Be("New Title");
            _unitOfWorkMock.Verify(u => u.SaveChangesAsync(It.IsAny<CancellationToken>()), Times.Once);
        }

        #endregion

        #region SyncQuizEventAsync

        [Fact]
        public async Task SyncQuizEventAsync_WhenEventExists_UpdatesExistingEvent()
        {
            var courseId = Guid.NewGuid();
            var userId = Guid.NewGuid();
            var quizId = Guid.NewGuid();
            var startDateTime = DateTime.UtcNow;

            var existingEvent = CalendarEvent.CreateFromQuiz(courseId, userId, quizId, "Old Quiz Title", startDateTime, 60);
            typeof(CalendarEvent).GetProperty("Id")!.SetValue(existingEvent, Guid.NewGuid());

            _calendarEventRepoMock.Setup(r => r.GetFirstOrDefaultAsync(It.IsAny<Expression<Func<CalendarEvent, bool>>>(), It.IsAny<CancellationToken>()))
                .ReturnsAsync(existingEvent);

            _calendarEventRepoMock.Setup(r => r.GetByIdForUpdateAsync(existingEvent.Id, It.IsAny<CancellationToken>()))
                .ReturnsAsync(existingEvent);

            await _sut.SyncQuizEventAsync(courseId, userId, quizId, "New Quiz Title", startDateTime, 90);

            existingEvent.Title.Should().Be("New Quiz Title");
            existingEvent.EndDateTime.Should().Be(startDateTime.AddMinutes(90));
            _unitOfWorkMock.Verify(u => u.SaveChangesAsync(It.IsAny<CancellationToken>()), Times.Once);
        }

        [Fact]
        public async Task SyncQuizEventAsync_WhenEventDoesNotExist_CreatesNewEvent()
        {
            var courseId = Guid.NewGuid();
            var userId = Guid.NewGuid();
            var quizId = Guid.NewGuid();
            var startDateTime = DateTime.UtcNow;

            _calendarEventRepoMock.Setup(r => r.GetFirstOrDefaultAsync(It.IsAny<Expression<Func<CalendarEvent, bool>>>(), It.IsAny<CancellationToken>()))
                .ReturnsAsync((CalendarEvent?)null);

            await _sut.SyncQuizEventAsync(courseId, userId, quizId, "Quiz Title", startDateTime, 60);

            _calendarEventRepoMock.Verify(r => r.AddAsync(It.Is<CalendarEvent>(e => e.Title == "Quiz Title" && e.LinkedEntityId == quizId), It.IsAny<CancellationToken>()), Times.Once);
            _unitOfWorkMock.Verify(u => u.SaveChangesAsync(It.IsAny<CancellationToken>()), Times.Once);
        }

        #endregion
    }
}
