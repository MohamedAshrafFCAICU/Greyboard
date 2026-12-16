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
using FCAI.Greyboard.Domain.Repositories;
using FCAI.Greyboard.Application.Abstraction.SharedKernel.Services;
using Greyboard.Application.Abstractions.Admin.Services;
using Greyboard.Application.Abstractions.CourseManagement.DTOs;
using Greyboard.Application.Abstractions.CourseManagement.Enums;
using Greyboard.Application.Abstractions.Notifications.Services;
using Greyboard.Application.Abstractions.UserManagement.Services;
using Greyboard.Application.Abstractions.UserManagement.DTOs;
using Greyboard.Application.CourseManagement.Services;
using Greyboard.Application.SharedKernel.Exceptions;
using Greyboard.Domain.Entities.CourseManagement;
using Greyboard.Domain.Entities.CourseManagement.Enums;
using Greyboard.Domain.Entities.Admin.Enums;
using INotificationService = Greyboard.Application.Abstractions.Notifications.Services.INotificationService;
using MockQueryable.Moq;

namespace FCAI.Greyboard.Application.UnitTests.CourseManagement
{
    public class CourseServiceTests
    {
        private readonly Mock<IUnitOfWork> _unitOfWorkMock;
        private readonly Mock<ICourseEnrollmentRepository> _enrollmentRepositoryMock;
        private readonly Mock<ICourseRepository> _courseRepositoryMock;
        private readonly Mock<IFileStorageService> _fileStorageServiceMock;
        private readonly Mock<IIdentityService> _identityServiceMock;
        private readonly Mock<INotificationService> _notificationServiceMock;
        private readonly Mock<IAuditLogger> _auditLoggerMock;
        private readonly Mock<ILogger<CourseService>> _loggerMock;
        private readonly CourseService _sut;

        public CourseServiceTests()
        {
            _unitOfWorkMock = new Mock<IUnitOfWork>();
            _enrollmentRepositoryMock = new Mock<ICourseEnrollmentRepository>();
            _courseRepositoryMock = new Mock<ICourseRepository>();
            _fileStorageServiceMock = new Mock<IFileStorageService>();
            _identityServiceMock = new Mock<IIdentityService>();
            _notificationServiceMock = new Mock<INotificationService>();
            _auditLoggerMock = new Mock<IAuditLogger>();
            _loggerMock = new Mock<ILogger<CourseService>>();

            // Setup transaction mock to just execute the function
            _unitOfWorkMock.Setup(u => u.ExecuteInTransactionAsync(It.IsAny<Func<CancellationToken, Task>>(), It.IsAny<CancellationToken>()))
                .Returns<Func<CancellationToken, Task>, CancellationToken>((func, ct) => func(ct));
                
            _unitOfWorkMock.Setup(u => u.ExecuteInTransactionAsync(It.IsAny<Func<CancellationToken, Task<CreateCourseResponse>>>(), It.IsAny<CancellationToken>()))
                .Returns<Func<CancellationToken, Task<CreateCourseResponse>>, CancellationToken>((func, ct) => func(ct));

            _unitOfWorkMock.Setup(u => u.ExecuteInTransactionAsync(It.IsAny<Func<CancellationToken, Task<JoinCourseResponse>>>(), It.IsAny<CancellationToken>()))
                .Returns<Func<CancellationToken, Task<JoinCourseResponse>>, CancellationToken>((func, ct) => func(ct));

            _identityServiceMock.Setup(i => i.GetUserProfileAsync(It.IsAny<Guid>(), It.IsAny<CancellationToken>()))
                .ReturnsAsync(new UserProfileResponse { FirstName = "John", LastName = "Doe" });

            _sut = new CourseService(
                _unitOfWorkMock.Object,
                _enrollmentRepositoryMock.Object,
                _courseRepositoryMock.Object,
                _fileStorageServiceMock.Object,
                _identityServiceMock.Object,
                _notificationServiceMock.Object,
                _auditLoggerMock.Object,
                _loggerMock.Object);
        }

        #region CreateCourseAsync Tests

        [Fact]
        public async Task CreateCourseAsync_WithValidDetails_CreatesCourseAndEnrollment()
        {
            var userId = Guid.NewGuid();
            var request = new CreateOrUpdateCourseRequest
            {
                CourseName = "Test Course",
                CourseCode = "TC101",
                Description = "A test course",
                IdGenType = StudentIdGenerationType.Manual,
                Visibility = CourseVisibility.Public
            };

            var courseRepoMock = new Mock<IGenericRepository<Course, Guid>>();
            courseRepoMock.Setup(r => r.ExistsAsync(It.IsAny<Expression<Func<Course, bool>>>(), It.IsAny<CancellationToken>()))
                .ReturnsAsync(false);
            _unitOfWorkMock.Setup(u => u.Repository<Course, Guid>()).Returns(courseRepoMock.Object);

            var result = await _sut.CreateCourseAsync(userId, request);

            result.Should().NotBeNull();
            result.CourseName.Should().Be("Test Course");
            
            courseRepoMock.Verify(r => r.AddAsync(It.IsAny<Course>(), It.IsAny<CancellationToken>()), Times.Once);
            _enrollmentRepositoryMock.Verify(r => r.AddAsync(It.IsAny<CourseEnrollment>(), It.IsAny<CancellationToken>()), Times.Once);
            _unitOfWorkMock.Verify(u => u.SaveChangesAsync(It.IsAny<CancellationToken>()), Times.Once);
            _auditLoggerMock.Verify(a => a.RecordAuditLogAsync(userId, "John Doe", AuditAction.Create, AuditEntityType.Course, It.IsAny<string>(), It.IsAny<string>(), null, null, null, It.IsAny<CancellationToken>()), Times.Once);
        }

        [Fact]
        public async Task CreateCourseAsync_WithCoverImage_UploadsImageAndCreatesCourse()
        {
            var userId = Guid.NewGuid();
            var request = new CreateOrUpdateCourseRequest { CourseName = "Test" };
            var stream = new MemoryStream();
            var fileName = "cover.jpg";

            var courseRepoMock = new Mock<IGenericRepository<Course, Guid>>();
            courseRepoMock.Setup(r => r.ExistsAsync(It.IsAny<Expression<Func<Course, bool>>>(), It.IsAny<CancellationToken>())).ReturnsAsync(false);
            _unitOfWorkMock.Setup(u => u.Repository<Course, Guid>()).Returns(courseRepoMock.Object);

            _fileStorageServiceMock.Setup(f => f.SaveFileAsync(stream, fileName, It.IsAny<string>(), It.IsAny<FileStorageOptions>(), It.IsAny<CancellationToken>()))
                .ReturnsAsync(new FileStorageResult { Success = true, Url = "uploaded-url.jpg" });

            var result = await _sut.CreateCourseAsync(userId, request, stream, fileName, "image/jpeg");

            result.Should().NotBeNull();
            _fileStorageServiceMock.Verify(f => f.SaveFileAsync(stream, fileName, It.IsAny<string>(), It.IsAny<FileStorageOptions>(), It.IsAny<CancellationToken>()), Times.Once);
            courseRepoMock.Verify(r => r.AddAsync(It.Is<Course>(c => c.CoverImageUrl == "uploaded-url.jpg"), It.IsAny<CancellationToken>()), Times.Once);
        }

        [Fact]
        public async Task CreateCourseAsync_WithoutCoverImage_AssignsDefaultCoverImage()
        {
            var userId = Guid.NewGuid();
            var request = new CreateOrUpdateCourseRequest { CourseName = "Test" };

            Course createdCourse = null;
            var courseRepoMock = new Mock<IGenericRepository<Course, Guid>>();
            courseRepoMock.Setup(r => r.ExistsAsync(It.IsAny<Expression<Func<Course, bool>>>(), It.IsAny<CancellationToken>())).ReturnsAsync(false);
            courseRepoMock.Setup(r => r.AddAsync(It.IsAny<Course>(), It.IsAny<CancellationToken>()))
                .Callback<Course, CancellationToken>((c, ct) => createdCourse = c)
                .ReturnsAsync((Course c, CancellationToken ct) => c);

            _unitOfWorkMock.Setup(u => u.Repository<Course, Guid>()).Returns(courseRepoMock.Object);

            var result = await _sut.CreateCourseAsync(userId, request);

            createdCourse.Should().NotBeNull();
            createdCourse.CoverImageUrl.Should().Contain("/uploads/courses/Default Covers/Default Image");
        }

        #endregion

        #region GetCourseByIdAsync Tests

        [Fact]
        public async Task GetCourseByIdAsync_WhenCourseDoesNotExist_ThrowsNotFoundException()
        {
            var courseRepoMock = new Mock<IGenericRepository<Course, Guid>>();
            courseRepoMock.Setup(r => r.GetByIdAsync(It.IsAny<Guid>(), It.IsAny<CancellationToken>()))
                .ReturnsAsync((Course)null);
            _unitOfWorkMock.Setup(u => u.Repository<Course, Guid>()).Returns(courseRepoMock.Object);

            Func<Task> act = async () => await _sut.GetCourseByIdAsync(Guid.NewGuid(), Guid.NewGuid());

            await act.Should().ThrowAsync<NotFoundException>();
        }

        [Fact]
        public async Task GetCourseByIdAsync_WhenUserIsCreator_ReturnsCourseWithCreatorRole()
        {
            var courseId = Guid.NewGuid();
            var userId = Guid.NewGuid();
            var course = Course.Create(userId, "Test", "CODE", StudentIdGenerationType.Auto, "TC", "Desc", 100, false, null, CourseVisibility.Public, null, null, null);
            typeof(Course).GetProperty("Id").SetValue(course, courseId);

            var courseRepoMock = new Mock<IGenericRepository<Course, Guid>>();
            courseRepoMock.Setup(r => r.GetByIdAsync(courseId, It.IsAny<CancellationToken>()))
                .ReturnsAsync(course);
            _unitOfWorkMock.Setup(u => u.Repository<Course, Guid>()).Returns(courseRepoMock.Object);

            var result = await _sut.GetCourseByIdAsync(courseId, userId);

            result.Should().NotBeNull();
            result.UserRole.Should().Be(CourseUserRole.Creator.ToString());
        }

        [Fact]
        public async Task GetCourseByIdAsync_WhenUserIsStudent_ReturnsCourseWithStudentRole()
        {
            var courseId = Guid.NewGuid();
            var userId = Guid.NewGuid();
            var creatorId = Guid.NewGuid();
            var course = Course.Create(creatorId, "Test", "CODE", StudentIdGenerationType.Auto, "TC", "Desc", 100, false, null, CourseVisibility.Public, null, null, null);
            typeof(Course).GetProperty("Id").SetValue(course, courseId);
            
            var enrollment = CourseEnrollment.Create(courseId, userId, "123");
            enrollment.Accept(creatorId);

            var courseRepoMock = new Mock<IGenericRepository<Course, Guid>>();
            courseRepoMock.Setup(r => r.GetByIdAsync(courseId, It.IsAny<CancellationToken>()))
                .ReturnsAsync(course);
            _unitOfWorkMock.Setup(u => u.Repository<Course, Guid>()).Returns(courseRepoMock.Object);
            
            _enrollmentRepositoryMock.Setup(r => r.GetEnrollmentAsync(courseId, userId, It.IsAny<CancellationToken>()))
                .ReturnsAsync(enrollment);

            var result = await _sut.GetCourseByIdAsync(courseId, userId);

            result.Should().NotBeNull();
            result.UserRole.Should().Be(CourseUserRole.Student.ToString());
        }

        [Fact]
        public async Task GetCourseByIdAsync_WhenUserNotEnrolled_ThrowsForbiddenException()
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

            Func<Task> act = async () => await _sut.GetCourseByIdAsync(courseId, userId);

            await act.Should().ThrowAsync<ForbiddenException>();
        }

        #endregion

        #region UpdateCourseByIdAsync Tests

        [Fact]
        public async Task UpdateCourseByIdAsync_WhenCourseDoesNotExist_ThrowsNotFoundException()
        {
            var courseRepoMock = new Mock<IGenericRepository<Course, Guid>>();
            courseRepoMock.Setup(r => r.GetByIdForUpdateAsync(It.IsAny<Guid>(), It.IsAny<CancellationToken>()))
                .ReturnsAsync((Course)null);
            _unitOfWorkMock.Setup(u => u.Repository<Course, Guid>()).Returns(courseRepoMock.Object);

            Func<Task> act = async () => await _sut.UpdateCourseByIdAsync(Guid.NewGuid(), Guid.NewGuid(), new CreateOrUpdateCourseRequest());

            await act.Should().ThrowAsync<NotFoundException>();
        }

        [Fact]
        public async Task UpdateCourseByIdAsync_WhenUserIsNotCreator_ThrowsForbiddenException()
        {
            var courseId = Guid.NewGuid();
            var course = Course.Create(Guid.NewGuid(), "Test", "CODE", StudentIdGenerationType.Auto, "TC", "Desc", 100, false, null, CourseVisibility.Public, null, null, null);
            
            var courseRepoMock = new Mock<IGenericRepository<Course, Guid>>();
            courseRepoMock.Setup(r => r.GetByIdForUpdateAsync(courseId, It.IsAny<CancellationToken>()))
                .ReturnsAsync(course);
            _unitOfWorkMock.Setup(u => u.Repository<Course, Guid>()).Returns(courseRepoMock.Object);

            Func<Task> act = async () => await _sut.UpdateCourseByIdAsync(courseId, Guid.NewGuid(), new CreateOrUpdateCourseRequest());

            await act.Should().ThrowAsync<ForbiddenException>();
        }

        [Fact]
        public async Task UpdateCourseByIdAsync_WithValidDetails_UpdatesCourseAndLogsAction()
        {
            var courseId = Guid.NewGuid();
            var userId = Guid.NewGuid();
            var course = Course.Create(userId, "Test", "CODE", StudentIdGenerationType.Auto, "TC", "Desc", 100, false, null, CourseVisibility.Public, null, null, null);
            typeof(Course).GetProperty("Id").SetValue(course, courseId);
            
            var courseRepoMock = new Mock<IGenericRepository<Course, Guid>>();
            courseRepoMock.Setup(r => r.GetByIdForUpdateAsync(courseId, It.IsAny<CancellationToken>()))
                .ReturnsAsync(course);
            _unitOfWorkMock.Setup(u => u.Repository<Course, Guid>()).Returns(courseRepoMock.Object);

            var request = new CreateOrUpdateCourseRequest { CourseName = "Updated Test", AllowWaitlist = false };

            var result = await _sut.UpdateCourseByIdAsync(courseId, userId, request);

            result.CourseName.Should().Be("Updated Test");
            _unitOfWorkMock.Verify(u => u.SaveChangesAsync(It.IsAny<CancellationToken>()), Times.Once);
            _auditLoggerMock.Verify(a => a.RecordAuditLogAsync(userId, "John Doe", AuditAction.Update, AuditEntityType.Course, It.IsAny<string>(), It.IsAny<string>(), null, null, null, It.IsAny<CancellationToken>()), Times.Once);
        }

        #endregion

        #region LeaveCourseAsync Tests

        [Fact]
        public async Task LeaveCourseAsync_WhenCourseDoesNotExist_ThrowsNotFoundException()
        {
            var courseRepoMock = new Mock<IGenericRepository<Course, Guid>>();
            courseRepoMock.Setup(r => r.GetByIdForUpdateAsync(It.IsAny<Guid>(), It.IsAny<CancellationToken>()))
                .ReturnsAsync((Course)null);
            _unitOfWorkMock.Setup(u => u.Repository<Course, Guid>()).Returns(courseRepoMock.Object);

            Func<Task> act = async () => await _sut.LeaveCourseAsync(Guid.NewGuid(), Guid.NewGuid());

            await act.Should().ThrowAsync<NotFoundException>();
        }

        [Fact]
        public async Task LeaveCourseAsync_WhenUserIsCreator_ThrowsForbiddenException()
        {
            var courseId = Guid.NewGuid();
            var userId = Guid.NewGuid();
            var course = Course.Create(userId, "Test", "CODE", StudentIdGenerationType.Auto, "TC", "Desc", 100, false, null, CourseVisibility.Public, null, null, null);
            
            var courseRepoMock = new Mock<IGenericRepository<Course, Guid>>();
            courseRepoMock.Setup(r => r.GetByIdForUpdateAsync(courseId, It.IsAny<CancellationToken>()))
                .ReturnsAsync(course);
            _unitOfWorkMock.Setup(u => u.Repository<Course, Guid>()).Returns(courseRepoMock.Object);

            Func<Task> act = async () => await _sut.LeaveCourseAsync(courseId, userId);

            await act.Should().ThrowAsync<ForbiddenException>();
        }

        [Fact]
        public async Task LeaveCourseAsync_WhenUserIsNotAnActiveMember_ThrowsForbiddenException()
        {
            var courseId = Guid.NewGuid();
            var userId = Guid.NewGuid();
            var course = Course.Create(Guid.NewGuid(), "Test", "CODE", StudentIdGenerationType.Auto, "TC", "Desc", 100, false, null, CourseVisibility.Public, null, null, null);
            
            var courseRepoMock = new Mock<IGenericRepository<Course, Guid>>();
            courseRepoMock.Setup(r => r.GetByIdForUpdateAsync(courseId, It.IsAny<CancellationToken>()))
                .ReturnsAsync(course);
            _unitOfWorkMock.Setup(u => u.Repository<Course, Guid>()).Returns(courseRepoMock.Object);
            
            _enrollmentRepositoryMock.Setup(r => r.GetEnrollmentForUpdateAsync(courseId, userId, It.IsAny<CancellationToken>()))
                .ReturnsAsync((CourseEnrollment)null);

            Func<Task> act = async () => await _sut.LeaveCourseAsync(courseId, userId);

            await act.Should().ThrowAsync<ForbiddenException>();
        }

        [Fact]
        public async Task LeaveCourseAsync_WhenValidStudentLeaves_DecrementsEnrollmentAndLogsAction()
        {
            var courseId = Guid.NewGuid();
            var userId = Guid.NewGuid();
            var course = Course.Create(Guid.NewGuid(), "Test", "CODE", StudentIdGenerationType.Auto, "TC", "Desc", 100, false, null, CourseVisibility.Public, null, null, null);
            
            var enrollment = CourseEnrollment.Create(courseId, userId, "123");
            enrollment.Accept(Guid.NewGuid());
            course.IncrementEnrollmentCount();

            var courseRepoMock = new Mock<IGenericRepository<Course, Guid>>();
            courseRepoMock.Setup(r => r.GetByIdForUpdateAsync(courseId, It.IsAny<CancellationToken>()))
                .ReturnsAsync(course);
            _unitOfWorkMock.Setup(u => u.Repository<Course, Guid>()).Returns(courseRepoMock.Object);
            
            _enrollmentRepositoryMock.Setup(r => r.GetEnrollmentForUpdateAsync(courseId, userId, It.IsAny<CancellationToken>()))
                .ReturnsAsync(enrollment);

            await _sut.LeaveCourseAsync(courseId, userId);

            course.NumberOfStudentsEnrolled.Should().Be(0);
            enrollment.EnrollmentStatus.Should().Be(EnrollmentStatus.Left);
            _unitOfWorkMock.Verify(u => u.SaveChangesAsync(It.IsAny<CancellationToken>()), Times.Once);
            _auditLoggerMock.Verify(a => a.RecordAuditLogAsync(userId, "John Doe", AuditAction.Delete, AuditEntityType.Enrollment, It.IsAny<string>(), It.IsAny<string>(), null, null, null, It.IsAny<CancellationToken>()), Times.Once);
        }

        #endregion

        #region JoinCourseAsync Tests

        [Fact]
        public async Task JoinCourseAsync_WhenCourseIsDeleted_ThrowsBusinessRuleException()
        {
            var request = new JoinCourseRequest { CourseId = Guid.NewGuid() };
            var course = Course.Create(Guid.NewGuid(), "Test", "CODE", StudentIdGenerationType.Auto, "TC", "Desc", 100, false, null, CourseVisibility.Public, null, null, null);
            course.MarkAsDeleted("creator");
            
            var courseRepoMock = new Mock<IGenericRepository<Course, Guid>>();
            courseRepoMock.Setup(r => r.GetByIdForUpdateAsync(request.CourseId.Value, It.IsAny<CancellationToken>()))
                .ReturnsAsync(course);
            _unitOfWorkMock.Setup(u => u.Repository<Course, Guid>()).Returns(courseRepoMock.Object);

            Func<Task> act = async () => await _sut.JoinCourseAsync(Guid.NewGuid(), request);

            await act.Should().ThrowAsync<BusinessRuleException>().WithMessage("*deleted*");
        }

        [Fact]
        public async Task JoinCourseAsync_WhenCreatorAttemptsToJoin_ThrowsBusinessRuleException()
        {
            var userId = Guid.NewGuid();
            var request = new JoinCourseRequest { CourseId = Guid.NewGuid() };
            var course = Course.Create(userId, "Test", "CODE", StudentIdGenerationType.Auto, "TC", "Desc", 100, false, null, CourseVisibility.Public, null, null, null);
            
            var courseRepoMock = new Mock<IGenericRepository<Course, Guid>>();
            courseRepoMock.Setup(r => r.GetByIdForUpdateAsync(request.CourseId.Value, It.IsAny<CancellationToken>()))
                .ReturnsAsync(course);
            _unitOfWorkMock.Setup(u => u.Repository<Course, Guid>()).Returns(courseRepoMock.Object);

            Func<Task> act = async () => await _sut.JoinCourseAsync(userId, request);

            await act.Should().ThrowAsync<BusinessRuleException>().WithMessage("*creator*");
        }

        [Fact]
        public async Task JoinCourseAsync_WhenDomainDoesNotMatch_ThrowsBusinessRuleException()
        {
            var userId = Guid.NewGuid();
            var request = new JoinCourseRequest { CourseId = Guid.NewGuid() };
            var course = Course.Create(Guid.NewGuid(), "Test", "CODE", StudentIdGenerationType.Auto, "TC", "Desc", 100, false, "university.edu", CourseVisibility.Public, null, null, null);
            
            var courseRepoMock = new Mock<IGenericRepository<Course, Guid>>();
            courseRepoMock.Setup(r => r.GetByIdForUpdateAsync(request.CourseId.Value, It.IsAny<CancellationToken>()))
                .ReturnsAsync(course);
            _unitOfWorkMock.Setup(u => u.Repository<Course, Guid>()).Returns(courseRepoMock.Object);
            
            _identityServiceMock.Setup(i => i.GetUserEmailAsync(userId, It.IsAny<CancellationToken>()))
                .ReturnsAsync("user@gmail.com");

            Func<Task> act = async () => await _sut.JoinCourseAsync(userId, request);

            await act.Should().ThrowAsync<BusinessRuleException>().WithMessage("*domain*");
        }

        [Fact]
        public async Task JoinCourseAsync_WhenCourseIsFullAndWaitlistDisabled_ThrowsBusinessRuleException()
        {
            var userId = Guid.NewGuid();
            var request = new JoinCourseRequest { CourseId = Guid.NewGuid() };
            var course = Course.Create(Guid.NewGuid(), "Test", "CODE", StudentIdGenerationType.Auto, "TC", "Desc", 1, false, null, CourseVisibility.Public, null, null, null);
            course.IncrementEnrollmentCount(); // Course is now full (1/1)
            
            var courseRepoMock = new Mock<IGenericRepository<Course, Guid>>();
            courseRepoMock.Setup(r => r.GetByIdForUpdateAsync(request.CourseId.Value, It.IsAny<CancellationToken>()))
                .ReturnsAsync(course);
            _unitOfWorkMock.Setup(u => u.Repository<Course, Guid>()).Returns(courseRepoMock.Object);

            Func<Task> act = async () => await _sut.JoinCourseAsync(userId, request);

            await act.Should().ThrowAsync<BusinessRuleException>().WithMessage("*maximum number of students*");
        }

        [Fact]
        public async Task JoinCourseAsync_WithValidRequestAndSpace_AcceptsEnrollmentAndIncrementsCount()
        {
            var userId = Guid.NewGuid();
            var request = new JoinCourseRequest { CourseId = Guid.NewGuid() };
            var course = Course.Create(Guid.NewGuid(), "Test", "CODE", StudentIdGenerationType.Auto, "TC", "Desc", 10, false, null, CourseVisibility.Public, null, null, null);
            
            var courseRepoMock = new Mock<IGenericRepository<Course, Guid>>();
            courseRepoMock.Setup(r => r.GetByIdForUpdateAsync(request.CourseId.Value, It.IsAny<CancellationToken>()))
                .ReturnsAsync(course);
            _unitOfWorkMock.Setup(u => u.Repository<Course, Guid>()).Returns(courseRepoMock.Object);

            _enrollmentRepositoryMock.Setup(r => r.GetMaxAutoStudentIdAsync(course.Id, It.IsAny<CancellationToken>()))
                .ReturnsAsync(100);

            var result = await _sut.JoinCourseAsync(userId, request);

            result.Should().NotBeNull();
            result.Status.Should().Be("Enrolled");
            course.NumberOfStudentsEnrolled.Should().Be(1);
            _enrollmentRepositoryMock.Verify(r => r.AddAsync(It.Is<CourseEnrollment>(e => e.EnrollmentStatus == EnrollmentStatus.Accepted), It.IsAny<CancellationToken>()), Times.Once);
            _unitOfWorkMock.Verify(u => u.SaveChangesAsync(It.IsAny<CancellationToken>()), Times.Once);
        }

        #endregion

        #region DeleteCourseAsync Tests

        [Fact]
        public async Task DeleteCourseAsync_WhenCourseDoesNotExist_ThrowsNotFoundException()
        {
            var courseRepoMock = new Mock<IGenericRepository<Course, Guid>>();
            courseRepoMock.Setup(r => r.GetByIdForUpdateAsync(It.IsAny<Guid>(), It.IsAny<CancellationToken>()))
                .ReturnsAsync((Course)null);
            _unitOfWorkMock.Setup(u => u.Repository<Course, Guid>()).Returns(courseRepoMock.Object);

            Func<Task> act = async () => await _sut.DeleteCourseAsync(Guid.NewGuid(), Guid.NewGuid());

            await act.Should().ThrowAsync<NotFoundException>();
        }

        [Fact]
        public async Task DeleteCourseAsync_WhenUserIsNotCreator_ThrowsForbiddenException()
        {
            var courseId = Guid.NewGuid();
            var course = Course.Create(Guid.NewGuid(), "Test", "CODE", StudentIdGenerationType.Auto, "TC", "Desc", 100, false, null, CourseVisibility.Public, null, null, null);
            
            var courseRepoMock = new Mock<IGenericRepository<Course, Guid>>();
            courseRepoMock.Setup(r => r.GetByIdForUpdateAsync(courseId, It.IsAny<CancellationToken>()))
                .ReturnsAsync(course);
            _unitOfWorkMock.Setup(u => u.Repository<Course, Guid>()).Returns(courseRepoMock.Object);

            Func<Task> act = async () => await _sut.DeleteCourseAsync(courseId, Guid.NewGuid());

            await act.Should().ThrowAsync<ForbiddenException>();
        }

        [Fact]
        public async Task DeleteCourseAsync_WhenCourseAlreadyDeleted_ThrowsBusinessRuleException()
        {
            var courseId = Guid.NewGuid();
            var userId = Guid.NewGuid();
            var course = Course.Create(userId, "Test", "CODE", StudentIdGenerationType.Auto, "TC", "Desc", 100, false, null, CourseVisibility.Public, null, null, null);
            course.MarkAsDeleted(userId.ToString());

            var courseRepoMock = new Mock<IGenericRepository<Course, Guid>>();
            courseRepoMock.Setup(r => r.GetByIdForUpdateAsync(courseId, It.IsAny<CancellationToken>()))
                .ReturnsAsync(course);
            _unitOfWorkMock.Setup(u => u.Repository<Course, Guid>()).Returns(courseRepoMock.Object);

            Func<Task> act = async () => await _sut.DeleteCourseAsync(courseId, userId);

            await act.Should().ThrowAsync<BusinessRuleException>().WithMessage("*already been deleted*");
        }

        [Fact]
        public async Task DeleteCourseAsync_WhenValidRequest_MarksCourseAsDeleted()
        {
            var courseId = Guid.NewGuid();
            var userId = Guid.NewGuid();
            var course = Course.Create(userId, "Test", "CODE", StudentIdGenerationType.Auto, "TC", "Desc", 100, false, null, CourseVisibility.Public, null, null, null);
            
            var courseRepoMock = new Mock<IGenericRepository<Course, Guid>>();
            courseRepoMock.Setup(r => r.GetByIdForUpdateAsync(courseId, It.IsAny<CancellationToken>()))
                .ReturnsAsync(course);
            _unitOfWorkMock.Setup(u => u.Repository<Course, Guid>()).Returns(courseRepoMock.Object);

            await _sut.DeleteCourseAsync(courseId, userId);

            course.IsDeleted.Should().BeTrue();
            _unitOfWorkMock.Verify(u => u.SaveChangesAsync(It.IsAny<CancellationToken>()), Times.Once);
            _auditLoggerMock.Verify(a => a.RecordAuditLogAsync(userId, "John Doe", AuditAction.Delete, AuditEntityType.Course, It.IsAny<string>(), It.IsAny<string>(), null, null, null, It.IsAny<CancellationToken>()), Times.Once);
        }

        #endregion

        #region Archive / Unarchive & DTO Fields Tests

        [Fact]
        public async Task ArchiveCourseAsync_WhenCreatorAndActive_ArchivesCourseAndReturnsArchivedResponse()
        {
            var courseId = Guid.NewGuid();
            var creatorId = Guid.NewGuid();
            var course = Course.Create(creatorId, "Test", "CODE", StudentIdGenerationType.Auto, "TC", "Desc", 100, false, null, CourseVisibility.Public, null, null, null, allowDownloads: true);
            typeof(Course).GetProperty("Id")!.SetValue(course, courseId);

            var courseRepoMock = new Mock<IGenericRepository<Course, Guid>>();
            courseRepoMock.Setup(r => r.GetByIdForUpdateAsync(courseId, It.IsAny<CancellationToken>()))
                .ReturnsAsync(course);
            _unitOfWorkMock.Setup(u => u.Repository<Course, Guid>()).Returns(courseRepoMock.Object);

            var result = await _sut.ArchiveCourseAsync(courseId, creatorId);

            course.Status.Should().Be(CourseStatus.Archived);
            result.IsArchived.Should().BeTrue();
            result.Status.Should().Be(CourseStatus.Archived);
            result.IdGenType.Should().Be(StudentIdGenerationType.Auto);
            result.AllowDownloads.Should().BeTrue();
            _unitOfWorkMock.Verify(u => u.SaveChangesAsync(It.IsAny<CancellationToken>()), Times.Once);
            _auditLoggerMock.Verify(a => a.RecordAuditLogAsync(creatorId, "John Doe", AuditAction.CourseArchive, AuditEntityType.Course, courseId.ToString(), It.IsAny<string>(), null, null, null, It.IsAny<CancellationToken>()), Times.Once);
        }

        [Fact]
        public async Task ArchiveCourseAsync_WhenNotCreator_ThrowsForbiddenException()
        {
            var courseId = Guid.NewGuid();
            var course = Course.Create(Guid.NewGuid(), "Test", "CODE", StudentIdGenerationType.Manual);
            typeof(Course).GetProperty("Id")!.SetValue(course, courseId);

            var courseRepoMock = new Mock<IGenericRepository<Course, Guid>>();
            courseRepoMock.Setup(r => r.GetByIdForUpdateAsync(courseId, It.IsAny<CancellationToken>()))
                .ReturnsAsync(course);
            _unitOfWorkMock.Setup(u => u.Repository<Course, Guid>()).Returns(courseRepoMock.Object);

            Func<Task> act = () => _sut.ArchiveCourseAsync(courseId, Guid.NewGuid());

            await act.Should().ThrowAsync<ForbiddenException>();
        }

        [Fact]
        public async Task UnarchiveCourseAsync_WhenCreatorAndArchived_ActivatesCourse()
        {
            var courseId = Guid.NewGuid();
            var creatorId = Guid.NewGuid();
            var course = Course.Create(creatorId, "Test", "CODE", StudentIdGenerationType.Manual);
            typeof(Course).GetProperty("Id")!.SetValue(course, courseId);
            course.Archive();

            var courseRepoMock = new Mock<IGenericRepository<Course, Guid>>();
            courseRepoMock.Setup(r => r.GetByIdForUpdateAsync(courseId, It.IsAny<CancellationToken>()))
                .ReturnsAsync(course);
            _unitOfWorkMock.Setup(u => u.Repository<Course, Guid>()).Returns(courseRepoMock.Object);

            var result = await _sut.UnarchiveCourseAsync(courseId, creatorId);

            course.Status.Should().Be(CourseStatus.Active);
            result.IsArchived.Should().BeFalse();
            result.Status.Should().Be(CourseStatus.Active);
            result.AllowDownloads.Should().BeFalse();
            _unitOfWorkMock.Verify(u => u.SaveChangesAsync(It.IsAny<CancellationToken>()), Times.Once);
            _auditLoggerMock.Verify(a => a.RecordAuditLogAsync(creatorId, "John Doe", AuditAction.CourseActivate, AuditEntityType.Course, courseId.ToString(), It.IsAny<string>(), null, null, null, It.IsAny<CancellationToken>()), Times.Once);
        }

        [Fact]
        public async Task GetAllPublicCoursesAsync_ReturnsIdGenTypeAndAllowDownloads()
        {
            var userId = Guid.NewGuid();
            var projection = new CourseListProjection(
                Guid.NewGuid(), "Algorithms", "CS301", "Desc", null, 12,
                Guid.NewGuid(), "Dr. Ali", null, null,
                StudentIdGenerationType.Auto, true);

            _courseRepositoryMock
                .Setup(r => r.GetPublicCoursesNotEnrolledAsync(userId, null, 1, 10, It.IsAny<CancellationToken>()))
                .ReturnsAsync((new List<CourseListProjection> { projection }, 1));

            var result = await _sut.GetAllPublicCoursesAsync(userId, null, 1, 10);

            result.Items.Should().HaveCount(1);
            result.Items[0].IdGenType.Should().Be(StudentIdGenerationType.Auto);
            result.Items[0].AllowDownloads.Should().BeTrue();
        }

        [Fact]
        public async Task JoinCourseAsync_WhenRestrictToSingleDevice_BindsJoiningDevice()
        {
            var courseId = Guid.NewGuid();
            var creatorId = Guid.NewGuid();
            var studentId = Guid.NewGuid();
            var course = Course.Create(
                creatorId, "Protected Course", "CODE1234", StudentIdGenerationType.Auto,
                visibility: CourseVisibility.Public, restrictToSingleDevice: true);
            typeof(Course).GetProperty("Id")!.SetValue(course, courseId);

            var courseRepoMock = new Mock<IGenericRepository<Course, Guid>>();
            courseRepoMock.Setup(r => r.GetByIdForUpdateAsync(courseId, It.IsAny<CancellationToken>()))
                .ReturnsAsync(course);
            _unitOfWorkMock.Setup(u => u.Repository<Course, Guid>()).Returns(courseRepoMock.Object);

            _enrollmentRepositoryMock.Setup(r => r.GetEnrollmentIncludingDeletedForUpdateAsync(courseId, studentId, It.IsAny<CancellationToken>()))
                .ReturnsAsync((CourseEnrollment?)null);
            _enrollmentRepositoryMock.Setup(r => r.GetMaxAutoStudentIdAsync(courseId, It.IsAny<CancellationToken>()))
                .ReturnsAsync(0);

            CourseEnrollment? addedEnrollment = null;
            _enrollmentRepositoryMock.Setup(r => r.AddAsync(It.IsAny<CourseEnrollment>(), It.IsAny<CancellationToken>()))
                .Callback<CourseEnrollment, CancellationToken>((e, _) => addedEnrollment = e)
                .Returns(Task.CompletedTask);

            var request = new JoinCourseRequest
            {
                CourseId = courseId,
                DeviceId = "desktop-abc123",
                DeviceName = "Greyboard Desktop (PC-01)",
                DevicePlatform = "ElectronDesktop"
            };

            await _sut.JoinCourseAsync(studentId, request);

            addedEnrollment.Should().NotBeNull();
            addedEnrollment!.BoundDeviceId.Should().Be("desktop-abc123");
            addedEnrollment.BoundDeviceName.Should().Be("Greyboard Desktop (PC-01)");
            addedEnrollment.BoundDevicePlatform.Should().Be("ElectronDesktop");
            addedEnrollment.DeviceBoundAt.Should().NotBeNull();
        }

        [Fact]
        public async Task JoinCourseAsync_WhenRestrictToSingleDeviceAndNoDeviceId_ThrowsBusinessRuleException()
        {
            var courseId = Guid.NewGuid();
            var creatorId = Guid.NewGuid();
            var studentId = Guid.NewGuid();
            var course = Course.Create(
                creatorId, "Protected Course", "CODE1234", StudentIdGenerationType.Auto,
                visibility: CourseVisibility.Public, restrictToSingleDevice: true);
            typeof(Course).GetProperty("Id")!.SetValue(course, courseId);

            var courseRepoMock = new Mock<IGenericRepository<Course, Guid>>();
            courseRepoMock.Setup(r => r.GetByIdForUpdateAsync(courseId, It.IsAny<CancellationToken>()))
                .ReturnsAsync(course);
            _unitOfWorkMock.Setup(u => u.Repository<Course, Guid>()).Returns(courseRepoMock.Object);

            _enrollmentRepositoryMock.Setup(r => r.GetEnrollmentIncludingDeletedForUpdateAsync(courseId, studentId, It.IsAny<CancellationToken>()))
                .ReturnsAsync((CourseEnrollment?)null);

            var request = new JoinCourseRequest { CourseId = courseId };

            Func<Task> act = () => _sut.JoinCourseAsync(studentId, request);

            await act.Should().ThrowAsync<BusinessRuleException>().WithMessage("*single device*");
        }

        #endregion
    }
}
