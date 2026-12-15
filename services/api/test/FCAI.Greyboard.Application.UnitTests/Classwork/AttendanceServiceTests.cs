using System;
using System.Collections.Generic;
using System.Threading;
using System.Threading.Tasks;
using FluentAssertions;
using Microsoft.Extensions.Logging;
using Moq;
using Xunit;
using FCAI.Greyboard.Application.Abstraction.SharedKernel.Services;
using FCAI.Greyboard.Domain.Repositories;
using Greyboard.Application.Abstractions.Classwork.DTOs;
using Greyboard.Application.Abstractions.UserManagement.Services;
using Greyboard.Application.Abstractions.UserManagement.DTOs;
using Greyboard.Application.Classwork.Services;
using Greyboard.Application.SharedKernel.Exceptions;
using Greyboard.Domain.Entities.CourseManagement;
using Greyboard.Domain.Entities.CourseManagement.Enums;
using Greyboard.Domain.Entities.Admin.Enums;
using FCAI.Greyboard.Domain.Entities.Classwork.Attendance;
using FCAI.Greyboard.Domain.Entities.Classwork.Grade;
using Greyboard.Application.Abstractions.Admin.Services;
using Greyboard.Domain.SharedKernel.Base;

namespace FCAI.Greyboard.Application.UnitTests.Classwork
{
    public class AttendanceServiceTests
    {
        private readonly Mock<IUnitOfWork> _unitOfWorkMock;
        private readonly Mock<ICourseEnrollmentRepository> _enrollmentRepositoryMock;
        private readonly Mock<IAttendanceRepository> _attendanceRepositoryMock;
        private readonly Mock<IIdentityService> _identityServiceMock;
        private readonly Mock<IAuditLogger> _auditLoggerMock;
        private readonly Mock<ILogger<AttendanceService>> _loggerMock;
        private readonly Mock<IGradeRepository> _gradeRepositoryMock;
        private readonly AttendanceService _sut;

        public AttendanceServiceTests()
        {
            _unitOfWorkMock = new Mock<IUnitOfWork>();
            _enrollmentRepositoryMock = new Mock<ICourseEnrollmentRepository>();
            _attendanceRepositoryMock = new Mock<IAttendanceRepository>();
            _identityServiceMock = new Mock<IIdentityService>();
            _auditLoggerMock = new Mock<IAuditLogger>();
            _loggerMock = new Mock<ILogger<AttendanceService>>();
            _gradeRepositoryMock = new Mock<IGradeRepository>();

            _identityServiceMock.Setup(i => i.GetUserProfileAsync(It.IsAny<Guid>(), It.IsAny<CancellationToken>()))
                .ReturnsAsync(new UserProfileResponse { FirstName = "John", LastName = "Doe" });

            _unitOfWorkMock.Setup(u => u.ExecuteInTransactionAsync(It.IsAny<Func<CancellationToken, Task>>(), It.IsAny<CancellationToken>()))
                .Returns((Func<CancellationToken, Task> action, CancellationToken ct) => action(ct));

            _unitOfWorkMock.Setup(u => u.ExecuteInTransactionAsync(It.IsAny<Func<CancellationToken, Task<GenerateQRCodeResponse>>>(), It.IsAny<CancellationToken>()))
                .Returns((Func<CancellationToken, Task<GenerateQRCodeResponse>> action, CancellationToken ct) => action(ct));

            _sut = new AttendanceService(
                _unitOfWorkMock.Object,
                _enrollmentRepositoryMock.Object,
                _attendanceRepositoryMock.Object,
                _identityServiceMock.Object,
                _auditLoggerMock.Object,
                _loggerMock.Object,
                _gradeRepositoryMock.Object);
        }

        #region GenerateQRCodeAsync Tests

        [Fact]
        public async Task GenerateQRCodeAsync_WhenUserIsStudent_ThrowsForbiddenException()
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

            var request = new GenerateQRCodeRequest { TopicName = "Lec 1", DurationInMinutes = 10, Points = 5 };
            Func<Task> act = async () => await _sut.GenerateQRCodeAsync(courseId, userId, request);

            await act.Should().ThrowAsync<ForbiddenException>();
        }

        [Fact]
        public async Task GenerateQRCodeAsync_WhenValidRequest_CreatesAttendanceAndQR()
        {
            var courseId = Guid.NewGuid();
            var userId = Guid.NewGuid();
            var course = Course.Create(userId, "Test", "CODE", StudentIdGenerationType.Auto, "TC", "Desc", 100, false, null, CourseVisibility.Public, null, null, null);
            typeof(Course).GetProperty("Id").SetValue(course, courseId);

            var courseRepoMock = new Mock<IGenericRepository<Course, Guid>>();
            courseRepoMock.Setup(r => r.GetByIdAsync(courseId, It.IsAny<CancellationToken>())).ReturnsAsync(course);
            _unitOfWorkMock.Setup(u => u.Repository<Course, Guid>()).Returns(courseRepoMock.Object);

            var attendanceRepoMock = new Mock<IGenericRepository<Attendance, Guid>>();
            var qrCodeRepoMock = new Mock<IGenericRepository<QRCode, Guid>>();
            var gradeItemRepoMock = new Mock<IGenericRepository<GradeItem, Guid>>();

            _unitOfWorkMock.Setup(u => u.Repository<Attendance, Guid>()).Returns(attendanceRepoMock.Object);
            _unitOfWorkMock.Setup(u => u.Repository<QRCode, Guid>()).Returns(qrCodeRepoMock.Object);
            _unitOfWorkMock.Setup(u => u.Repository<GradeItem, Guid>()).Returns(gradeItemRepoMock.Object);

            _gradeRepositoryMock.Setup(g => g.GetMaxOrderIndexAsync(courseId, It.IsAny<CancellationToken>())).ReturnsAsync(1);

            var request = new GenerateQRCodeRequest { TopicName = "Lec 1", DurationInMinutes = 10, Points = 5 };
            var result = await _sut.GenerateQRCodeAsync(courseId, userId, request);

            result.Should().NotBeNull();
            result.TopicName.Should().Be("Lec 1");
            
            attendanceRepoMock.Verify(r => r.AddAsync(It.IsAny<Attendance>(), It.IsAny<CancellationToken>()), Times.Once);
            qrCodeRepoMock.Verify(r => r.AddAsync(It.IsAny<QRCode>(), It.IsAny<CancellationToken>()), Times.Once);
            gradeItemRepoMock.Verify(r => r.AddAsync(It.IsAny<GradeItem>(), It.IsAny<CancellationToken>()), Times.Once);
            _unitOfWorkMock.Verify(u => u.SaveChangesAsync(It.IsAny<CancellationToken>()), Times.Once);
        }

        #endregion

        #region ScanQRCodeAsync Tests

        [Fact]
        public async Task ScanQRCodeAsync_WhenUserIsInstructor_ThrowsForbiddenException()
        {
            var courseId = Guid.NewGuid();
            var userId = Guid.NewGuid();
            var course = Course.Create(userId, "Test", "CODE", StudentIdGenerationType.Auto, "TC", "Desc", 100, false, null, CourseVisibility.Public, null, null, null);
            typeof(Course).GetProperty("Id").SetValue(course, courseId);

            var courseRepoMock = new Mock<IGenericRepository<Course, Guid>>();
            courseRepoMock.Setup(r => r.GetByIdAsync(courseId, It.IsAny<CancellationToken>())).ReturnsAsync(course);
            _unitOfWorkMock.Setup(u => u.Repository<Course, Guid>()).Returns(courseRepoMock.Object);

            var request = new ScanQRCodeRequest { Code = "XYZ" };
            Func<Task> act = async () => await _sut.ScanQRCodeAsync(courseId, userId, request);

            await act.Should().ThrowAsync<ForbiddenException>();
        }

        [Fact]
        public async Task ScanQRCodeAsync_WhenQRExpired_ThrowsBusinessRuleException()
        {
            var courseId = Guid.NewGuid();
            var userId = Guid.NewGuid();
            var course = Course.Create(Guid.NewGuid(), "Test", "CODE", StudentIdGenerationType.Auto, "TC", "Desc", 100, false, null, CourseVisibility.Public, null, null, null);
            typeof(Course).GetProperty("Id").SetValue(course, courseId);

            var enrollment = CourseEnrollment.Create(courseId, userId);
            enrollment.Accept(Guid.NewGuid());

            var courseRepoMock = new Mock<IGenericRepository<Course, Guid>>();
            courseRepoMock.Setup(r => r.GetByIdAsync(courseId, It.IsAny<CancellationToken>())).ReturnsAsync(course);
            _unitOfWorkMock.Setup(u => u.Repository<Course, Guid>()).Returns(courseRepoMock.Object);

            _enrollmentRepositoryMock.Setup(r => r.GetEnrollmentAsync(courseId, userId, It.IsAny<CancellationToken>()))
                .ReturnsAsync(enrollment);

            var qrCode = QRCode.Create(Guid.NewGuid(), Guid.NewGuid(), "XYZ", 10, 100);
            typeof(Entity<Guid>).GetProperty("CreatedOn").SetValue(qrCode, DateTime.UtcNow.AddMinutes(-20));
            _attendanceRepositoryMock.Setup(r => r.GetQRCodeByCodeAsync("XYZ", It.IsAny<CancellationToken>())).ReturnsAsync(qrCode);

            var request = new ScanQRCodeRequest { Code = "XYZ" };
            Func<Task> act = async () => await _sut.ScanQRCodeAsync(courseId, userId, request);

            await act.Should().ThrowAsync<BusinessRuleException>().WithMessage("*expired*");
        }

        #endregion

        #region GetAllAttendancesAsync Tests

        [Fact]
        public async Task GetAllAttendancesAsync_MapsIsPublishedFromProjection()
        {
            var courseId = Guid.NewGuid();
            var userId = Guid.NewGuid();
            var course = Course.Create(userId, "Test", "CODE", StudentIdGenerationType.Auto, "TC", "Desc", 100, false, null, CourseVisibility.Public, null, null, null);
            typeof(Course).GetProperty("Id")!.SetValue(course, courseId);

            var courseRepoMock = new Mock<IGenericRepository<Course, Guid>>();
            courseRepoMock.Setup(r => r.GetByIdAsync(courseId, It.IsAny<CancellationToken>())).ReturnsAsync(course);
            _unitOfWorkMock.Setup(u => u.Repository<Course, Guid>()).Returns(courseRepoMock.Object);

            var attendanceId = Guid.NewGuid();
            _attendanceRepositoryMock
                .Setup(r => r.GetAllAttendancesWithScansAsync(courseId, It.IsAny<CancellationToken>()))
                .ReturnsAsync(new List<AttendanceWithScansProjection>
                {
                    new(attendanceId, "Lecture 1", 2, 5m, true, [])
                });

            var result = await _sut.GetAllAttendancesAsync(courseId, userId);

            result.Should().ContainSingle();
            result[0].IsPublished.Should().BeTrue();
        }

        #endregion
    }
}
