using System.Linq.Expressions;
using FCAI.Greyboard.Domain.Repositories;
using FluentAssertions;
using Greyboard.Application.Abstractions.Calendar.DTOs;
using Greyboard.Application.Calendar.Services;
using Greyboard.Application.SharedKernel.Exceptions;
using Greyboard.Domain.Entities.Calendar;
using Greyboard.Domain.Entities.Calendar.Enums;
using Greyboard.Domain.Entities.CourseManagement;
using Greyboard.Domain.Entities.CourseManagement.Enums;
using Microsoft.Extensions.Logging;
using Moq;
using Xunit;

namespace FCAI.Greyboard.Application.UnitTests.Calendar
{
    public class UserCalendarServiceTests
    {
        private readonly Mock<IUnitOfWork> _unitOfWorkMock;
        private readonly Mock<IUserEnrolledCourseRepository> _userEnrolledCourseRepoMock;
        private readonly Mock<ILogger<UserCalendarService>> _loggerMock;
        private readonly Mock<IGenericRepository<UserCalendarEvent, Guid>> _userEventRepoMock;
        private readonly Mock<IGenericRepository<Course, Guid>> _courseRepoMock;
        private readonly Mock<IGenericRepository<CalendarEvent, Guid>> _calendarEventRepoMock;
        private readonly UserCalendarService _sut;

        public UserCalendarServiceTests()
        {
            _unitOfWorkMock = new Mock<IUnitOfWork>();
            _userEnrolledCourseRepoMock = new Mock<IUserEnrolledCourseRepository>();
            _loggerMock = new Mock<ILogger<UserCalendarService>>();

            _userEventRepoMock = new Mock<IGenericRepository<UserCalendarEvent, Guid>>();
            _courseRepoMock = new Mock<IGenericRepository<Course, Guid>>();
            _calendarEventRepoMock = new Mock<IGenericRepository<CalendarEvent, Guid>>();

            _unitOfWorkMock.Setup(u => u.Repository<UserCalendarEvent, Guid>()).Returns(_userEventRepoMock.Object);
            _unitOfWorkMock.Setup(u => u.Repository<Course, Guid>()).Returns(_courseRepoMock.Object);
            _unitOfWorkMock.Setup(u => u.Repository<CalendarEvent, Guid>()).Returns(_calendarEventRepoMock.Object);

            _sut = new UserCalendarService(
                _unitOfWorkMock.Object,
                _userEnrolledCourseRepoMock.Object,
                _loggerMock.Object);
        }

        #region CreateEventAsync

        [Fact]
        public async Task CreateEventAsync_WhenValidNonRecurring_CreatesAndSavesEvent()
        {
            var userId = Guid.NewGuid();
            var request = new CreateUserCalendarEventRequest { Title = "T", StartDateTime = DateTime.UtcNow, EndDateTime = DateTime.UtcNow.AddHours(1) };

            var result = await _sut.CreateEventAsync(userId, request);

            result.Should().NotBeNull();
            result.Should().HaveCount(1);
            result.First().Title.Should().Be("T");

            _userEventRepoMock.Verify(r => r.AddAsync(It.Is<UserCalendarEvent>(e => e.UserId == userId && e.Title == "T"), It.IsAny<CancellationToken>()), Times.Once);
            _unitOfWorkMock.Verify(u => u.SaveChangesAsync(It.IsAny<CancellationToken>()), Times.Once);
        }

        #endregion

        #region UpdateEventAsync

        [Fact]
        public async Task UpdateEventAsync_WhenEventNotFound_ThrowsNotFoundException()
        {
            var eventId = Guid.NewGuid();
            var userId = Guid.NewGuid();
            var request = new UpdateUserCalendarEventRequest { Title = "New Title", StartDateTime = DateTime.UtcNow, EndDateTime = DateTime.UtcNow.AddHours(1) };

            _userEventRepoMock.Setup(r => r.GetByIdForUpdateAsync(eventId, It.IsAny<CancellationToken>()))
                .ReturnsAsync((UserCalendarEvent?)null);

            Func<Task> act = async () => await _sut.UpdateEventAsync(eventId, userId, request);

            await act.Should().ThrowAsync<NotFoundException>();
        }

        [Fact]
        public async Task UpdateEventAsync_WhenValid_UpdatesAndSavesEvent()
        {
            var eventId = Guid.NewGuid();
            var userId = Guid.NewGuid();
            var userEvent = UserCalendarEvent.Create(userId, "Old Title", DateTime.UtcNow, DateTime.UtcNow.AddHours(1), "Desc", "color");
            typeof(UserCalendarEvent).GetProperty("Id")!.SetValue(userEvent, eventId);

            _userEventRepoMock.Setup(r => r.GetByIdForUpdateAsync(eventId, It.IsAny<CancellationToken>()))
                .ReturnsAsync(userEvent);

            var request = new UpdateUserCalendarEventRequest { Title = "New Title", StartDateTime = DateTime.UtcNow, EndDateTime = DateTime.UtcNow.AddHours(2) };

            var result = await _sut.UpdateEventAsync(eventId, userId, request);

            result.Should().NotBeNull();
            result.Title.Should().Be("New Title");
            
            _unitOfWorkMock.Verify(u => u.SaveChangesAsync(It.IsAny<CancellationToken>()), Times.Once);
        }

        #endregion

        #region DeleteEventAsync

        [Fact]
        public async Task DeleteEventAsync_WhenValid_DeletesAndSaves()
        {
            var eventId = Guid.NewGuid();
            var userId = Guid.NewGuid();
            var userEvent = UserCalendarEvent.Create(userId, "Title", DateTime.UtcNow, DateTime.UtcNow.AddHours(1), "Desc", "color");
            typeof(UserCalendarEvent).GetProperty("Id")!.SetValue(userEvent, eventId);

            _userEventRepoMock.Setup(r => r.GetByIdForUpdateAsync(eventId, It.IsAny<CancellationToken>()))
                .ReturnsAsync(userEvent);

            await _sut.DeleteEventAsync(eventId, userId);

            userEvent.IsDeleted.Should().BeTrue();
            _unitOfWorkMock.Verify(u => u.SaveChangesAsync(It.IsAny<CancellationToken>()), Times.Once);
        }

        #endregion

        #region GetAggregatedEventsAsync

        [Fact]
        public async Task GetAggregatedEventsAsync_WhenCalled_ReturnsCombinedEvents()
        {
            var userId = Guid.NewGuid();
            var courseId = Guid.NewGuid();

            _userEnrolledCourseRepoMock.Setup(r => r.GetUserCourseIdsAsync(userId, It.IsAny<CancellationToken>()))
                .ReturnsAsync(new List<Guid> { courseId });

            var course = Course.Create(Guid.NewGuid(), "C1", "C1", StudentIdGenerationType.Auto, "TC", "Desc", 100, false, null, CourseVisibility.Public, null, null, null);
            typeof(Course).GetProperty("Id")!.SetValue(course, courseId);

            _courseRepoMock.Setup(r => r.GetAsync(It.IsAny<Expression<Func<Course, bool>>>(), It.IsAny<CancellationToken>()))
                .ReturnsAsync(new List<Course> { course });

            var courseEvent = CalendarEvent.Create(courseId, Guid.NewGuid(), "Course Event", DateTime.UtcNow, DateTime.UtcNow.AddHours(1), CalendarEventType.Lecture, null);
            typeof(CalendarEvent).GetProperty("Id")!.SetValue(courseEvent, Guid.NewGuid());

            _calendarEventRepoMock.Setup(r => r.GetAsync(It.IsAny<Expression<Func<CalendarEvent, bool>>>(), It.IsAny<CancellationToken>()))
                .ReturnsAsync(new List<CalendarEvent> { courseEvent });

            var userEvent = UserCalendarEvent.Create(userId, "Personal Event", DateTime.UtcNow, DateTime.UtcNow.AddHours(1), null, "red");
            typeof(UserCalendarEvent).GetProperty("Id")!.SetValue(userEvent, Guid.NewGuid());

            _userEventRepoMock.Setup(r => r.GetAsync(It.IsAny<Expression<Func<UserCalendarEvent, bool>>>(), It.IsAny<CancellationToken>()))
                .ReturnsAsync(new List<UserCalendarEvent> { userEvent });

            var result = await _sut.GetAggregatedEventsAsync(userId);

            result.Should().NotBeNull();
            result.Should().HaveCount(2);
            result.Should().ContainSingle(e => e.EventSource == "course" && e.Title == "Course Event");
            result.Should().ContainSingle(e => e.EventSource == "personal" && e.Title == "Personal Event");
        }

        #endregion
    }
}
