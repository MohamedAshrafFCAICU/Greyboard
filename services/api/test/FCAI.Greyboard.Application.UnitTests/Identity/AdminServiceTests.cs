using System;
using System.Collections.Generic;
using System.Linq;
using System.Linq.Expressions;
using System.Threading;
using System.Threading.Tasks;
using FluentAssertions;
using Moq;
using Xunit;
using Microsoft.AspNetCore.Identity;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.Logging;
using Microsoft.Extensions.Options;
using Greyboard.Domain.Entities.UserManagement;
using Greyboard.Domain.Entities.CourseManagement;
using FCAI.Greyboard.Domain.Repositories;
using Greyboard.Application.Abstractions.Admin.DTOs;
using Greyboard.Application.SharedKernel.Exceptions;
using Greyboard.Infrastructure.Persistence.Admin;
using Greyboard.Infrastructure.Persistence.Context;
using Greyboard.Infrastructure.SharedKernel.FileStorage;
using Greyboard.Domain.Entities.Admin.Enums;
using Greyboard.Domain.Entities.Admin;
using MockQueryable.Moq;
using Greyboard.Domain.Entities.Notifications;
using Greyboard.Domain.Entities.Notifications.Enums;
using Greyboard.Infrastructure.Persistence.Identity;
using Microsoft.AspNetCore.Http;
using MediatR;
using Greyboard.Domain.Entities.CourseManagement.Enums;
using Greyboard.Domain.Entities.UserManagement.Enums;

namespace FCAI.Greyboard.Application.UnitTests.Identity
{
    public class AdminServiceTests : IDisposable
    {
        private readonly ApplicationDbContext _dbContext;
        private readonly Mock<UserManager<ApplicationUser>> _userManagerMock;
        private readonly Mock<IUnitOfWork> _unitOfWorkMock;
        private readonly Mock<ILogger<AdminService>> _loggerMock;
        private readonly Mock<IOptions<FileStorageSettings>> _fileStorageSettingsMock;
        
        private readonly Mock<IGenericRepository<AuditLog, Guid>> _auditLogRepoMock;
        private readonly Mock<IGenericRepository<Course, Guid>> _courseRepoMock;
        private readonly Mock<IGenericRepository<SystemAnnouncement, Guid>> _systemAnnouncementRepoMock;

        private readonly AdminService _sut;

        public AdminServiceTests()
        {
            var options = new DbContextOptionsBuilder<ApplicationDbContext>()
                .UseInMemoryDatabase(databaseName: Guid.NewGuid().ToString())
                .Options;

            var httpContextAccessorMock = new Mock<IHttpContextAccessor>();
            var mediatorMock = new Mock<IMediator>();
            var dbContextLoggerMock = new Mock<ILogger<ApplicationDbContext>>();

            _dbContext = new ApplicationDbContext(options, httpContextAccessorMock.Object, mediatorMock.Object, dbContextLoggerMock.Object);

            var userStoreMock = new Mock<IUserStore<ApplicationUser>>();
            _userManagerMock = new Mock<UserManager<ApplicationUser>>(userStoreMock.Object, null!, null!, null!, null!, null!, null!, null!, null!);

            _unitOfWorkMock = new Mock<IUnitOfWork>();
            _loggerMock = new Mock<ILogger<AdminService>>();
            _fileStorageSettingsMock = new Mock<IOptions<FileStorageSettings>>();

            _fileStorageSettingsMock.Setup(s => s.Value).Returns(new FileStorageSettings
            {
                BasePath = "test_path",
                AllowedExtensions = new[] { ".jpg" }
            });

            _auditLogRepoMock = new Mock<IGenericRepository<AuditLog, Guid>>();
            _courseRepoMock = new Mock<IGenericRepository<Course, Guid>>();
            _systemAnnouncementRepoMock = new Mock<IGenericRepository<SystemAnnouncement, Guid>>();

            _unitOfWorkMock.Setup(u => u.Repository<AuditLog, Guid>()).Returns(_auditLogRepoMock.Object);
            _unitOfWorkMock.Setup(u => u.Repository<Course, Guid>()).Returns(_courseRepoMock.Object);
            _unitOfWorkMock.Setup(u => u.Repository<SystemAnnouncement, Guid>()).Returns(_systemAnnouncementRepoMock.Object);

            _unitOfWorkMock.Setup(u => u.SaveChangesAsync(It.IsAny<CancellationToken>()))
                .Returns((CancellationToken ct) => _dbContext.SaveChangesAsync(ct));

            _sut = new AdminService(
                _dbContext,
                _userManagerMock.Object,
                _unitOfWorkMock.Object,
                _loggerMock.Object,
                _fileStorageSettingsMock.Object);
        }

        public void Dispose()
        {
            _dbContext.Database.EnsureDeleted();
            _dbContext.Dispose();
        }

        #region CreateUserAsync Tests

        [Fact]
        public async Task CreateUserAsync_WhenEmailExists_ThrowsConflictException()
        {
            var request = new AdminCreateUserRequest { Email = "test@test.com", FirstName = "Test", LastName = "User", Password = "Password123!", Role = "Student" };
            _userManagerMock.Setup(u => u.FindByEmailAsync(request.Email)).ReturnsAsync(new ApplicationUser());

            Func<Task> act = async () => await _sut.CreateUserAsync(Guid.NewGuid(), request);

            await act.Should().ThrowAsync<ConflictException>().WithMessage("*already exists*");
        }

        [Fact]
        public async Task CreateUserAsync_WhenValidRequest_CreatesUserAndRecordsAuditLog()
        {
            var request = new AdminCreateUserRequest { Email = "test@test.com", FirstName = "Test", LastName = "User", Password = "Password123!", Role = "Student" };
            _userManagerMock.Setup(u => u.FindByEmailAsync(request.Email)).ReturnsAsync((ApplicationUser)null);
            _userManagerMock.Setup(u => u.CreateAsync(It.IsAny<ApplicationUser>(), request.Password)).ReturnsAsync(IdentityResult.Success);
            _userManagerMock.Setup(u => u.AddToRoleAsync(It.IsAny<ApplicationUser>(), request.Role)).ReturnsAsync(IdentityResult.Success);

            var result = await _sut.CreateUserAsync(Guid.NewGuid(), request);

            result.Should().NotBeNull();
            result.Email.Should().Be("test@test.com");
            result.FirstName.Should().Be("Test");
            
            _userManagerMock.Verify(u => u.CreateAsync(It.IsAny<ApplicationUser>(), request.Password), Times.Once);
            _userManagerMock.Verify(u => u.AddToRoleAsync(It.IsAny<ApplicationUser>(), request.Role), Times.Once);
            
            _auditLogRepoMock.Verify(r => r.AddAsync(It.IsAny<AuditLog>(), It.IsAny<CancellationToken>()), Times.Once);
            _unitOfWorkMock.Verify(u => u.SaveChangesAsync(It.IsAny<CancellationToken>()), Times.Once);
        }

        #endregion

        #region DeactivateUserAsync Tests

        [Fact]
        public async Task DeactivateUserAsync_WhenUserNotFound_ThrowsNotFoundException()
        {
            _userManagerMock.Setup(u => u.FindByIdAsync(It.IsAny<string>())).ReturnsAsync((ApplicationUser)null);

            Func<Task> act = async () => await _sut.DeactivateUserAsync(Guid.NewGuid(), Guid.NewGuid());

            await act.Should().ThrowAsync<NotFoundException>();
        }

        [Fact]
        public async Task DeactivateUserAsync_WhenValid_LocksUserOutAndRevokesSessions()
        {
            var userId = Guid.NewGuid();
            var user = new ApplicationUser { Id = userId };
            _userManagerMock.Setup(u => u.FindByIdAsync(userId.ToString())).ReturnsAsync(user);
            _userManagerMock.Setup(u => u.SetLockoutEnabledAsync(user, true)).ReturnsAsync(IdentityResult.Success);
            _userManagerMock.Setup(u => u.SetLockoutEndDateAsync(user, It.IsAny<DateTimeOffset>())).ReturnsAsync(IdentityResult.Success);
            _userManagerMock.Setup(u => u.UpdateSecurityStampAsync(user)).ReturnsAsync(IdentityResult.Success);

            var session = UserSession.Create(userId, "token", DateTime.UtcNow.AddHours(1));
            typeof(UserSession).GetProperty("Id")!.SetValue(session, Guid.NewGuid());
            typeof(UserSession).GetProperty("SessionStatus")!.SetValue(session, SessionStatus.Active);
            _dbContext.UserSessions.Add(session);
            await _dbContext.SaveChangesAsync();

            await _sut.DeactivateUserAsync(Guid.NewGuid(), userId);

            _userManagerMock.Verify(u => u.SetLockoutEnabledAsync(user, true), Times.Once);
            _userManagerMock.Verify(u => u.SetLockoutEndDateAsync(user, It.IsAny<DateTimeOffset>()), Times.Once);
            
            var updatedSession = await _dbContext.UserSessions.FindAsync(session.Id);
            updatedSession!.SessionStatus.Should().Be(SessionStatus.Revoked);
        }

        #endregion

        #region GetCoursesAsync Tests

        [Fact]
        public async Task GetCoursesAsync_WhenCalledWithNoFilters_ReturnsPaginatedCourses()
        {
            var user = new ApplicationUser { Id = Guid.NewGuid(), FirstName = "John", LastName = "Doe" };
            _userManagerMock.Setup(u => u.FindByIdAsync(user.Id.ToString())).ReturnsAsync(user);

            var course1 = Course.Create(user.Id, "Course 1", "C1", StudentIdGenerationType.Auto, "TC", "Desc", 100, false, null, CourseVisibility.Public, null, null, null);
            var course2 = Course.Create(user.Id, "Course 2", "C2", StudentIdGenerationType.Auto, "TC", "Desc", 100, false, null, CourseVisibility.Public, null, null, null);
            
            _dbContext.Courses.AddRange(course1, course2);
            await _dbContext.SaveChangesAsync();

            var request = new AdminCourseListRequest { PageIndex = 1, PageSize = 10 };

            var result = await _sut.GetCoursesAsync(request);

            result.Should().NotBeNull();
            result.TotalCount.Should().Be(2);
            result.Items.Should().HaveCount(2);
            result.Items.Should().Contain(c => c.CourseName == "Course 1");
        }

        [Fact]
        public async Task GetCoursesAsync_WithSearchFilter_ReturnsMatchingCourses()
        {
            var user = new ApplicationUser { Id = Guid.NewGuid() };
            _userManagerMock.Setup(u => u.FindByIdAsync(user.Id.ToString())).ReturnsAsync(user);

            var course1 = Course.Create(user.Id, "Match Course", "C1", StudentIdGenerationType.Auto, "TC", "Desc", 100, false, null, CourseVisibility.Public, null, null, null);
            var course2 = Course.Create(user.Id, "Other Course", "C2", StudentIdGenerationType.Auto, "TC", "Desc", 100, false, null, CourseVisibility.Public, null, null, null);
            
            _dbContext.Courses.AddRange(course1, course2);
            await _dbContext.SaveChangesAsync();

            var request = new AdminCourseListRequest { Search = "match", PageIndex = 1, PageSize = 10 };

            var result = await _sut.GetCoursesAsync(request);

            result.TotalCount.Should().Be(1);
            result.Items.First().CourseName.Should().Be("Match Course");
        }

        #endregion

        #region ForceArchiveCourseAsync Tests

        [Fact]
        public async Task ForceArchiveCourseAsync_WhenCourseNotFound_ThrowsNotFoundException()
        {
            _courseRepoMock.Setup(r => r.GetByIdForUpdateAsync(It.IsAny<Guid>(), It.IsAny<CancellationToken>())).ReturnsAsync((Course)null);

            Func<Task> act = async () => await _sut.ForceArchiveCourseAsync(Guid.NewGuid(), Guid.NewGuid());

            await act.Should().ThrowAsync<NotFoundException>();
        }

        [Fact]
        public async Task ForceArchiveCourseAsync_WhenValid_ArchivesCourseAndRecordsAudit()
        {
            var courseId = Guid.NewGuid();
            var course = Course.Create(Guid.NewGuid(), "Course 1", "C1", StudentIdGenerationType.Auto, "TC", "Desc", 100, false, null, CourseVisibility.Public, null, null, null);
            typeof(Course).GetProperty("Id")!.SetValue(course, courseId);

            _courseRepoMock.Setup(r => r.GetByIdForUpdateAsync(courseId, It.IsAny<CancellationToken>())).ReturnsAsync(course);

            await _sut.ForceArchiveCourseAsync(Guid.NewGuid(), courseId);

            course.Status.Should().Be(CourseStatus.Archived);
            _unitOfWorkMock.Verify(u => u.SaveChangesAsync(It.IsAny<CancellationToken>()), Times.AtLeastOnce());
            _auditLogRepoMock.Verify(r => r.AddAsync(It.Is<AuditLog>(a => a.Action == AuditAction.CourseArchive), It.IsAny<CancellationToken>()), Times.Once);
        }

        #endregion
        
        #region CreateSystemAnnouncementAsync Tests

        [Fact]
        public async Task CreateSystemAnnouncementAsync_WhenCalled_SavesAnnouncementAndNotifications()
        {
            var request = new CreateSystemAnnouncementRequest { Title = "System Update", Content = "Downtime expected", Priority = SystemAnnouncementPriority.High, TargetRole = "AllUsers" };
            var adminId = Guid.NewGuid();
            var admin = new ApplicationUser { Id = adminId, FirstName = "Admin", LastName = "User" };
            var user1 = new ApplicationUser { Id = Guid.NewGuid() };
            
            _userManagerMock.Setup(u => u.FindByIdAsync(adminId.ToString())).ReturnsAsync(admin);
            
            _dbContext.Users.Add(user1);
            await _dbContext.SaveChangesAsync();

            var result = await _sut.CreateSystemAnnouncementAsync(adminId, request);

            result.Should().NotBeNull();
            result.Title.Should().Be("System Update");
            
            _systemAnnouncementRepoMock.Verify(r => r.AddAsync(It.IsAny<SystemAnnouncement>(), It.IsAny<CancellationToken>()), Times.Once);
            _unitOfWorkMock.Verify(u => u.SaveChangesAsync(It.IsAny<CancellationToken>()), Times.AtLeastOnce());
            
            var notifications = await _dbContext.Notifications.ToListAsync();
            notifications.Should().HaveCount(1);
            notifications.First().Title.Should().Be("System Update");
            notifications.First().Type.Should().Be(NotificationType.SystemAnnouncement);
        }

        #endregion
    }
}
