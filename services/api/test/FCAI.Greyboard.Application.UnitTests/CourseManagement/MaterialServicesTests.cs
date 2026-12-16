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
    public class MaterialServicesTests
    {
        private readonly Mock<IUnitOfWork> _unitOfWorkMock;
        private readonly Mock<ICourseEnrollmentRepository> _enrollmentRepositoryMock;
        private readonly Mock<IIdentityService> _identityServiceMock;
        private readonly Mock<IAuditLogger> _auditLoggerMock;
        private readonly Mock<INotificationService> _notificationServiceMock;
        private readonly Mock<IFileStorageService> _fileStorageServiceMock;
        
        private readonly MaterialModuleService _moduleService;
        private readonly CourseMaterialService _materialService;

        public MaterialServicesTests()
        {
            _unitOfWorkMock = new Mock<IUnitOfWork>();
            _enrollmentRepositoryMock = new Mock<ICourseEnrollmentRepository>();
            _identityServiceMock = new Mock<IIdentityService>();
            _auditLoggerMock = new Mock<IAuditLogger>();
            _notificationServiceMock = new Mock<INotificationService>();
            _fileStorageServiceMock = new Mock<IFileStorageService>();

            _identityServiceMock.Setup(i => i.GetUserProfileAsync(It.IsAny<Guid>(), It.IsAny<CancellationToken>()))
                .ReturnsAsync(new UserProfileResponse { FirstName = "Jane", LastName = "Doe" });

            _moduleService = new MaterialModuleService(
                _unitOfWorkMock.Object,
                _enrollmentRepositoryMock.Object,
                _identityServiceMock.Object,
                _auditLoggerMock.Object,
                new Mock<ILogger<MaterialModuleService>>().Object);

            _materialService = new CourseMaterialService(
                _unitOfWorkMock.Object,
                _enrollmentRepositoryMock.Object,
                _fileStorageServiceMock.Object,
                _identityServiceMock.Object,
                _auditLoggerMock.Object,
                _notificationServiceMock.Object,
                new Mock<ILogger<CourseMaterialService>>().Object);
        }

        #region MaterialModuleService Tests

        [Fact]
        public async Task CreateModuleAsync_WhenUserIsStudent_ThrowsForbiddenException()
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

            var request = new CreateOrUpdateMaterialModuleRequest { Name = "Week 1", Description = "Intro" };
            Func<Task> act = async () => await _moduleService.CreateModuleAsync(courseId, userId, request);

            await act.Should().ThrowAsync<ForbiddenException>();
        }

        [Fact]
        public async Task CreateModuleAsync_WhenUserIsInstructor_CreatesModuleAndLogs()
        {
            var courseId = Guid.NewGuid();
            var userId = Guid.NewGuid();
            var course = Course.Create(userId, "Test", "CODE", StudentIdGenerationType.Auto, "TC", "Desc", 100, false, null, CourseVisibility.Public, null, null, null);
            typeof(Course).GetProperty("Id").SetValue(course, courseId);

            var courseRepoMock = new Mock<IGenericRepository<Course, Guid>>();
            courseRepoMock.Setup(r => r.GetByIdAsync(courseId, It.IsAny<CancellationToken>()))
                .ReturnsAsync(course);
                
            var moduleRepoMock = new Mock<IGenericRepository<MaterialModule, Guid>>();
            moduleRepoMock.Setup(r => r.CountAsync(It.IsAny<Expression<Func<MaterialModule, bool>>>(), It.IsAny<CancellationToken>()))
                .ReturnsAsync(0);
                
            _unitOfWorkMock.Setup(u => u.Repository<Course, Guid>()).Returns(courseRepoMock.Object);
            _unitOfWorkMock.Setup(u => u.Repository<MaterialModule, Guid>()).Returns(moduleRepoMock.Object);

            var request = new CreateOrUpdateMaterialModuleRequest { Name = "Week 1", Description = "Intro" };
            var result = await _moduleService.CreateModuleAsync(courseId, userId, request);

            result.Should().NotBeNull();
            result.Name.Should().Be("Week 1");
            result.OrderIndex.Should().Be(1);
            
            moduleRepoMock.Verify(r => r.AddAsync(It.IsAny<MaterialModule>(), It.IsAny<CancellationToken>()), Times.Once);
            _unitOfWorkMock.Verify(u => u.SaveChangesAsync(It.IsAny<CancellationToken>()), Times.Once);
            _auditLoggerMock.Verify(a => a.RecordAuditLogAsync(userId, "Jane Doe", AuditAction.Create, AuditEntityType.Material, It.IsAny<string>(), It.IsAny<string>(), null, null, null, It.IsAny<CancellationToken>()), Times.Once);
        }

        [Fact]
        public async Task UpdateModuleAsync_WhenModuleDoesNotExist_ThrowsNotFoundException()
        {
            var courseId = Guid.NewGuid();
            var userId = Guid.NewGuid();
            var moduleId = Guid.NewGuid();
            var course = Course.Create(userId, "Test", "CODE", StudentIdGenerationType.Auto, "TC", "Desc", 100, false, null, CourseVisibility.Public, null, null, null);
            typeof(Course).GetProperty("Id").SetValue(course, courseId);

            var courseRepoMock = new Mock<IGenericRepository<Course, Guid>>();
            courseRepoMock.Setup(r => r.GetByIdAsync(courseId, It.IsAny<CancellationToken>()))
                .ReturnsAsync(course);
                
            var moduleRepoMock = new Mock<IGenericRepository<MaterialModule, Guid>>();
            moduleRepoMock.Setup(r => r.GetByIdForUpdateAsync(moduleId, It.IsAny<CancellationToken>()))
                .ReturnsAsync((MaterialModule)null);
                
            _unitOfWorkMock.Setup(u => u.Repository<Course, Guid>()).Returns(courseRepoMock.Object);
            _unitOfWorkMock.Setup(u => u.Repository<MaterialModule, Guid>()).Returns(moduleRepoMock.Object);

            var request = new CreateOrUpdateMaterialModuleRequest { Name = "Week 2" };
            Func<Task> act = async () => await _moduleService.UpdateModuleAsync(courseId, moduleId, userId, request);

            await act.Should().ThrowAsync<NotFoundException>();
        }

        [Fact]
        public async Task GetModuleByIdAsync_WhenValid_ReturnsModule()
        {
            var courseId = Guid.NewGuid();
            var userId = Guid.NewGuid();
            var moduleId = Guid.NewGuid();
            var course = Course.Create(userId, "Test", "CODE", StudentIdGenerationType.Auto, "TC", "Desc", 100, false, null, CourseVisibility.Public, null, null, null);
            typeof(Course).GetProperty("Id").SetValue(course, courseId);

            var module = MaterialModule.Create(courseId, "Mod 1", 1, null);
            typeof(MaterialModule).GetProperty("Id").SetValue(module, moduleId);

            var courseRepoMock = new Mock<IGenericRepository<Course, Guid>>();
            courseRepoMock.Setup(r => r.GetByIdAsync(courseId, It.IsAny<CancellationToken>())).ReturnsAsync(course);
                
            var moduleRepoMock = new Mock<IGenericRepository<MaterialModule, Guid>>();
            moduleRepoMock.Setup(r => r.GetByIdAsync(moduleId, It.IsAny<CancellationToken>())).ReturnsAsync(module);
                
            _unitOfWorkMock.Setup(u => u.Repository<Course, Guid>()).Returns(courseRepoMock.Object);
            _unitOfWorkMock.Setup(u => u.Repository<MaterialModule, Guid>()).Returns(moduleRepoMock.Object);

            var result = await _moduleService.GetModuleByIdAsync(courseId, moduleId, userId);

            result.Should().NotBeNull();
            result.Name.Should().Be("Mod 1");
        }

        [Fact]
        public async Task DeleteModuleAsync_WhenValid_SoftDeletesModuleAndLogs()
        {
            var courseId = Guid.NewGuid();
            var userId = Guid.NewGuid();
            var moduleId = Guid.NewGuid();
            var course = Course.Create(userId, "Test", "CODE", StudentIdGenerationType.Auto, "TC", "Desc", 100, false, null, CourseVisibility.Public, null, null, null);
            typeof(Course).GetProperty("Id").SetValue(course, courseId);

            var module = MaterialModule.Create(courseId, "Mod 1", 1, null);
            typeof(MaterialModule).GetProperty("Id").SetValue(module, moduleId);

            var courseRepoMock = new Mock<IGenericRepository<Course, Guid>>();
            courseRepoMock.Setup(r => r.GetByIdAsync(courseId, It.IsAny<CancellationToken>())).ReturnsAsync(course);
                
            var moduleRepoMock = new Mock<IGenericRepository<MaterialModule, Guid>>();
            moduleRepoMock.Setup(r => r.GetByIdForUpdateAsync(moduleId, It.IsAny<CancellationToken>())).ReturnsAsync(module);
                
            _unitOfWorkMock.Setup(u => u.Repository<Course, Guid>()).Returns(courseRepoMock.Object);
            _unitOfWorkMock.Setup(u => u.Repository<MaterialModule, Guid>()).Returns(moduleRepoMock.Object);

            await _moduleService.DeleteModuleAsync(courseId, moduleId, userId);

            module.IsDeleted.Should().BeTrue();
            _unitOfWorkMock.Verify(u => u.SaveChangesAsync(It.IsAny<CancellationToken>()), Times.Once);
        }

        [Fact]
        public async Task ReorderModulesAsync_WhenValid_UpdatesOrderIndices()
        {
            var courseId = Guid.NewGuid();
            var userId = Guid.NewGuid();
            var moduleId1 = Guid.NewGuid();
            var moduleId2 = Guid.NewGuid();
            var course = Course.Create(userId, "Test", "CODE", StudentIdGenerationType.Auto, "TC", "Desc", 100, false, null, CourseVisibility.Public, null, null, null);
            typeof(Course).GetProperty("Id").SetValue(course, courseId);

            var module1 = MaterialModule.Create(courseId, "Mod 1", 1, null);
            typeof(MaterialModule).GetProperty("Id").SetValue(module1, moduleId1);
            
            var module2 = MaterialModule.Create(courseId, "Mod 2", 2, null);
            typeof(MaterialModule).GetProperty("Id").SetValue(module2, moduleId2);

            var courseRepoMock = new Mock<IGenericRepository<Course, Guid>>();
            courseRepoMock.Setup(r => r.GetByIdAsync(courseId, It.IsAny<CancellationToken>())).ReturnsAsync(course);
                
            var moduleRepoMock = new Mock<IGenericRepository<MaterialModule, Guid>>();
            moduleRepoMock.Setup(r => r.GetAsync(It.IsAny<Expression<Func<MaterialModule, bool>>>(), It.IsAny<CancellationToken>()))
                .ReturnsAsync(new List<MaterialModule> { module1, module2 });
                
            _unitOfWorkMock.Setup(u => u.Repository<Course, Guid>()).Returns(courseRepoMock.Object);
            _unitOfWorkMock.Setup(u => u.Repository<MaterialModule, Guid>()).Returns(moduleRepoMock.Object);

            var request = new ReorderMaterialModulesRequest { ModuleIds = new List<Guid> { moduleId2, moduleId1 } };
            var result = await _moduleService.ReorderModulesAsync(courseId, userId, request);

            result.Should().HaveCount(2);
            module1.OrderIndex.Should().Be(2);
            module2.OrderIndex.Should().Be(1);
            _unitOfWorkMock.Verify(u => u.SaveChangesAsync(It.IsAny<CancellationToken>()), Times.Once);
        }

        #endregion

        #region CourseMaterialService Tests

        [Fact]
        public async Task AddContentAsync_WhenFileUploadFails_ThrowsBusinessRuleException()
        {
            var courseId = Guid.NewGuid();
            var userId = Guid.NewGuid();
            var moduleId = Guid.NewGuid();
            var course = Course.Create(userId, "Test", "CODE", StudentIdGenerationType.Auto, "TC", "Desc", 100, false, null, CourseVisibility.Public, null, null, null);
            typeof(Course).GetProperty("Id").SetValue(course, courseId);

            var module = MaterialModule.Create(courseId, "Mod 1", 1, null);
            typeof(MaterialModule).GetProperty("Id").SetValue(module, moduleId);

            var courseRepoMock = new Mock<IGenericRepository<Course, Guid>>();
            courseRepoMock.Setup(r => r.GetByIdAsync(courseId, It.IsAny<CancellationToken>())).ReturnsAsync(course);
                
            var moduleRepoMock = new Mock<IGenericRepository<MaterialModule, Guid>>();
            moduleRepoMock.Setup(r => r.GetByIdAsync(moduleId, It.IsAny<CancellationToken>())).ReturnsAsync(module);
                
            _unitOfWorkMock.Setup(u => u.Repository<Course, Guid>()).Returns(courseRepoMock.Object);
            _unitOfWorkMock.Setup(u => u.Repository<MaterialModule, Guid>()).Returns(moduleRepoMock.Object);

            _fileStorageServiceMock.Setup(f => f.SaveFileAsync(It.IsAny<Stream>(), It.IsAny<string>(), It.IsAny<string>(), It.IsAny<FileStorageOptions>(), It.IsAny<CancellationToken>()))
                .ReturnsAsync(new FileStorageResult { Success = false, ErrorMessage = "Disk full" });

            using var stream = new MemoryStream();
            Func<Task> act = async () => await _materialService.AddContentAsync(courseId, moduleId, userId, stream, "test.pdf", "application/pdf");

            await act.Should().ThrowAsync<BusinessRuleException>().WithMessage("*upload*");
        }

        [Fact]
        public async Task AddContentAsync_WhenValid_UploadsFileAndSavesMaterial()
        {
            var courseId = Guid.NewGuid();
            var userId = Guid.NewGuid();
            var moduleId = Guid.NewGuid();
            var course = Course.Create(userId, "Test", "CODE", StudentIdGenerationType.Auto, "TC", "Desc", 100, false, null, CourseVisibility.Public, null, null, null);
            typeof(Course).GetProperty("Id").SetValue(course, courseId);

            var module = MaterialModule.Create(courseId, "Mod 1", 1, null);
            typeof(MaterialModule).GetProperty("Id").SetValue(module, moduleId);

            var courseRepoMock = new Mock<IGenericRepository<Course, Guid>>();
            courseRepoMock.Setup(r => r.GetByIdAsync(courseId, It.IsAny<CancellationToken>())).ReturnsAsync(course);
                
            var moduleRepoMock = new Mock<IGenericRepository<MaterialModule, Guid>>();
            moduleRepoMock.Setup(r => r.GetByIdAsync(moduleId, It.IsAny<CancellationToken>())).ReturnsAsync(module);
            
            var materialRepoMock = new Mock<IGenericRepository<CourseMaterial, Guid>>();
            materialRepoMock.Setup(r => r.CountAsync(It.IsAny<Expression<Func<CourseMaterial, bool>>>(), It.IsAny<CancellationToken>())).ReturnsAsync(0);
                
            _unitOfWorkMock.Setup(u => u.Repository<Course, Guid>()).Returns(courseRepoMock.Object);
            _unitOfWorkMock.Setup(u => u.Repository<MaterialModule, Guid>()).Returns(moduleRepoMock.Object);
            _unitOfWorkMock.Setup(u => u.Repository<CourseMaterial, Guid>()).Returns(materialRepoMock.Object);

            _fileStorageServiceMock.Setup(f => f.SaveFileAsync(It.IsAny<Stream>(), It.IsAny<string>(), It.IsAny<string>(), It.IsAny<FileStorageOptions>(), It.IsAny<CancellationToken>()))
                .ReturnsAsync(new FileStorageResult { Success = true, FilePath = "/files/test.pdf", Size = 1024 });

            using var stream = new MemoryStream();
            var result = await _materialService.AddContentAsync(courseId, moduleId, userId, stream, "test.pdf", "application/pdf");

            result.Should().NotBeNull();
            result.FileName.Should().Be("test.pdf");
            
            materialRepoMock.Verify(r => r.AddAsync(It.Is<CourseMaterial>(m => m.FileName == "test.pdf"), It.IsAny<CancellationToken>()), Times.Once);
            _unitOfWorkMock.Verify(u => u.SaveChangesAsync(It.IsAny<CancellationToken>()), Times.Once);
        }

        [Fact]
        public async Task RemoveContentAsync_WhenValid_SoftDeletesMaterial()
        {
            var courseId = Guid.NewGuid();
            var userId = Guid.NewGuid();
            var moduleId = Guid.NewGuid();
            var materialId = Guid.NewGuid();
            
            var course = Course.Create(userId, "Test", "CODE", StudentIdGenerationType.Auto, "TC", "Desc", 100, false, null, CourseVisibility.Public, null, null, null);
            typeof(Course).GetProperty("Id").SetValue(course, courseId);

            var material = CourseMaterial.Create(moduleId, "doc.pdf", "/doc", ".pdf", 100, 1);
            typeof(CourseMaterial).GetProperty("Id").SetValue(material, materialId);

            var courseRepoMock = new Mock<IGenericRepository<Course, Guid>>();
            courseRepoMock.Setup(r => r.GetByIdAsync(courseId, It.IsAny<CancellationToken>())).ReturnsAsync(course);
            
            var materialRepoMock = new Mock<IGenericRepository<CourseMaterial, Guid>>();
            materialRepoMock.Setup(r => r.GetByIdForUpdateAsync(materialId, It.IsAny<CancellationToken>())).ReturnsAsync(material);
                
            _unitOfWorkMock.Setup(u => u.Repository<Course, Guid>()).Returns(courseRepoMock.Object);
            _unitOfWorkMock.Setup(u => u.Repository<CourseMaterial, Guid>()).Returns(materialRepoMock.Object);

            await _materialService.RemoveContentAsync(courseId, moduleId, materialId, userId);

            material.IsDeleted.Should().BeTrue();
            _unitOfWorkMock.Verify(u => u.SaveChangesAsync(It.IsAny<CancellationToken>()), Times.Once);
        }

        [Fact]
        public async Task DownloadContentAsync_WhenValid_ReturnsFileDownloadResult()
        {
            var courseId = Guid.NewGuid();
            var userId = Guid.NewGuid();
            var moduleId = Guid.NewGuid();
            var materialId = Guid.NewGuid();
            var course = Course.Create(userId, "Test", "CODE", StudentIdGenerationType.Auto, "TC", "Desc", 100, false, null, CourseVisibility.Public, null, null, null);
            typeof(Course).GetProperty("Id").SetValue(course, courseId);

            var material = CourseMaterial.Create(moduleId, "test.pdf", "/files/test.pdf", ".pdf", 100, 1);
            typeof(CourseMaterial).GetProperty("Id").SetValue(material, materialId);

            var courseRepoMock = new Mock<IGenericRepository<Course, Guid>>();
            courseRepoMock.Setup(r => r.GetByIdAsync(courseId, It.IsAny<CancellationToken>())).ReturnsAsync(course);
                
            var materialRepoMock = new Mock<IGenericRepository<CourseMaterial, Guid>>();
            materialRepoMock.Setup(r => r.GetByIdAsync(materialId, It.IsAny<CancellationToken>())).ReturnsAsync(material);
                
            _unitOfWorkMock.Setup(u => u.Repository<Course, Guid>()).Returns(courseRepoMock.Object);
            _unitOfWorkMock.Setup(u => u.Repository<CourseMaterial, Guid>()).Returns(materialRepoMock.Object);

            var fileResult = new FileDownloadResult { FileName = "some_name.pdf", ContentType = "application/pdf" };
            _fileStorageServiceMock.Setup(f => f.DownloadFileAsync("/files/test.pdf", It.IsAny<CancellationToken>()))
                .ReturnsAsync(fileResult);

            var result = await _materialService.DownloadContentAsync(courseId, moduleId, materialId, userId);

            result.Should().NotBeNull();
            result.FileName.Should().Be("test.pdf");
            result.ContentType.Should().Be("application/pdf");
        }

        [Fact]
        public async Task ReorderContentAsync_WhenValid_UpdatesOrderIndices()
        {
            var courseId = Guid.NewGuid();
            var userId = Guid.NewGuid();
            var moduleId = Guid.NewGuid();
            var materialId1 = Guid.NewGuid();
            var materialId2 = Guid.NewGuid();
            
            var course = Course.Create(userId, "Test", "CODE", StudentIdGenerationType.Auto, "TC", "Desc", 100, false, null, CourseVisibility.Public, null, null, null);
            typeof(Course).GetProperty("Id").SetValue(course, courseId);
            
            var module = MaterialModule.Create(courseId, "Mod 1", 1, null);
            typeof(MaterialModule).GetProperty("Id").SetValue(module, moduleId);

            var material1 = CourseMaterial.Create(moduleId, "doc1.pdf", "/doc1", ".pdf", 100, 1);
            typeof(CourseMaterial).GetProperty("Id").SetValue(material1, materialId1);
            
            var material2 = CourseMaterial.Create(moduleId, "doc2.pdf", "/doc2", ".pdf", 100, 2);
            typeof(CourseMaterial).GetProperty("Id").SetValue(material2, materialId2);

            var courseRepoMock = new Mock<IGenericRepository<Course, Guid>>();
            courseRepoMock.Setup(r => r.GetByIdAsync(courseId, It.IsAny<CancellationToken>())).ReturnsAsync(course);
            
            var moduleRepoMock = new Mock<IGenericRepository<MaterialModule, Guid>>();
            moduleRepoMock.Setup(r => r.GetByIdAsync(moduleId, It.IsAny<CancellationToken>())).ReturnsAsync(module);
            
            var materialRepoMock = new Mock<IGenericRepository<CourseMaterial, Guid>>();
            materialRepoMock.Setup(r => r.GetAsync(It.IsAny<Expression<Func<CourseMaterial, bool>>>(), It.IsAny<CancellationToken>()))
                .ReturnsAsync(new List<CourseMaterial> { material1, material2 });
                
            _unitOfWorkMock.Setup(u => u.Repository<Course, Guid>()).Returns(courseRepoMock.Object);
            _unitOfWorkMock.Setup(u => u.Repository<MaterialModule, Guid>()).Returns(moduleRepoMock.Object);
            _unitOfWorkMock.Setup(u => u.Repository<CourseMaterial, Guid>()).Returns(materialRepoMock.Object);

            var request = new ReorderCourseMaterialsRequest { MaterialIds = new List<Guid> { materialId2, materialId1 } };
            var result = await _materialService.ReorderContentAsync(courseId, moduleId, userId, request);

            result.Should().HaveCount(2);
            material1.OrderIndex.Should().Be(2);
            material2.OrderIndex.Should().Be(1);
            _unitOfWorkMock.Verify(u => u.SaveChangesAsync(It.IsAny<CancellationToken>()), Times.Once);
        }

        [Fact]
        public async Task GetAllModulesAsync_ExcludesSoftDeletedModules()
        {
            var courseId = Guid.NewGuid();
            var userId = Guid.NewGuid();
            var course = Course.Create(userId, "Test", "CODE", StudentIdGenerationType.Auto);
            typeof(Course).GetProperty("Id")!.SetValue(course, courseId);

            var activeModule = MaterialModule.Create(courseId, "Week 1", 1, null);
            var deletedModule = MaterialModule.Create(courseId, "Week 2 (deleted)", 2, null);
            deletedModule.MarkAsDeleted(userId.ToString());

            var courseRepoMock = new Mock<IGenericRepository<Course, Guid>>();
            courseRepoMock.Setup(r => r.GetByIdAsync(courseId, It.IsAny<CancellationToken>())).ReturnsAsync(course);

            var moduleRepoMock = new Mock<IGenericRepository<MaterialModule, Guid>>();
            moduleRepoMock.Setup(r => r.GetAsync(It.IsAny<Expression<Func<MaterialModule, bool>>>(), It.IsAny<CancellationToken>()))
                .ReturnsAsync(new List<MaterialModule> { activeModule, deletedModule });

            _unitOfWorkMock.Setup(u => u.Repository<Course, Guid>()).Returns(courseRepoMock.Object);
            _unitOfWorkMock.Setup(u => u.Repository<MaterialModule, Guid>()).Returns(moduleRepoMock.Object);

            var result = await _moduleService.GetAllModulesAsync(courseId, userId);

            result.Should().HaveCount(1);
            result[0].Name.Should().Be("Week 1");
        }

        [Fact]
        public async Task StreamContentAsync_WhenValid_ReturnsSeekableStreamWithMaterialFileName()
        {
            var courseId = Guid.NewGuid();
            var userId = Guid.NewGuid();
            var moduleId = Guid.NewGuid();
            var materialId = Guid.NewGuid();
            var course = Course.Create(userId, "Test", "CODE", StudentIdGenerationType.Auto);
            typeof(Course).GetProperty("Id")!.SetValue(course, courseId);

            var material = CourseMaterial.Create(moduleId, "lecture1.mp4", "/files/lecture1.mp4", ".mp4", 1024, 1);
            typeof(CourseMaterial).GetProperty("Id")!.SetValue(material, materialId);

            var courseRepoMock = new Mock<IGenericRepository<Course, Guid>>();
            courseRepoMock.Setup(r => r.GetByIdAsync(courseId, It.IsAny<CancellationToken>())).ReturnsAsync(course);

            var materialRepoMock = new Mock<IGenericRepository<CourseMaterial, Guid>>();
            materialRepoMock.Setup(r => r.GetByIdAsync(materialId, It.IsAny<CancellationToken>())).ReturnsAsync(material);

            _unitOfWorkMock.Setup(u => u.Repository<Course, Guid>()).Returns(courseRepoMock.Object);
            _unitOfWorkMock.Setup(u => u.Repository<CourseMaterial, Guid>()).Returns(materialRepoMock.Object);

            using var ms = new MemoryStream(new byte[] { 1, 2, 3, 4 });
            _fileStorageServiceMock
                .Setup(f => f.OpenReadStreamAsync("/files/lecture1.mp4", It.IsAny<CancellationToken>()))
                .ReturnsAsync(new FileStreamDownloadResult
                {
                    Content = ms,
                    FileName = "stored_uuid.mp4",
                    ContentType = "video/mp4",
                    Size = 4
                });

            var result = await _materialService.StreamContentAsync(courseId, moduleId, materialId, userId);

            result.Should().NotBeNull();
            result.FileName.Should().Be("lecture1.mp4");
            result.ContentType.Should().Be("video/mp4");
            result.Content.CanSeek.Should().BeTrue();
        }

        [Fact]
        public async Task StreamContentAsync_WhenStudentDownloadsNonDownloadableMaterial_ThrowsForbiddenException()
        {
            var courseId = Guid.NewGuid();
            var creatorId = Guid.NewGuid();
            var studentId = Guid.NewGuid();
            var moduleId = Guid.NewGuid();
            var materialId = Guid.NewGuid();

            var course = Course.Create(creatorId, "Test", "CODE", StudentIdGenerationType.Auto);
            typeof(Course).GetProperty("Id")!.SetValue(course, courseId);

            var enrollment = CourseEnrollment.Create(courseId, studentId);
            enrollment.Accept(creatorId);

            var material = CourseMaterial.Create(moduleId, "slides.pdf", "/files/slides.pdf", ".pdf", 500, 1, isDownloadable: false, isScreenProtected: false);
            typeof(CourseMaterial).GetProperty("Id")!.SetValue(material, materialId);

            var courseRepoMock = new Mock<IGenericRepository<Course, Guid>>();
            courseRepoMock.Setup(r => r.GetByIdAsync(courseId, It.IsAny<CancellationToken>())).ReturnsAsync(course);
            var materialRepoMock = new Mock<IGenericRepository<CourseMaterial, Guid>>();
            materialRepoMock.Setup(r => r.GetByIdAsync(materialId, It.IsAny<CancellationToken>())).ReturnsAsync(material);

            _unitOfWorkMock.Setup(u => u.Repository<Course, Guid>()).Returns(courseRepoMock.Object);
            _unitOfWorkMock.Setup(u => u.Repository<CourseMaterial, Guid>()).Returns(materialRepoMock.Object);
            _enrollmentRepositoryMock.Setup(r => r.GetEnrollmentAsync(courseId, studentId, It.IsAny<CancellationToken>())).ReturnsAsync(enrollment);

            Func<Task> act = () => _materialService.StreamContentAsync(courseId, moduleId, materialId, studentId, isInlineView: false);

            await act.Should().ThrowAsync<ForbiddenException>().WithMessage("*Downloading*");
        }

        [Fact]
        public async Task StreamContentAsync_WhenStudentViewsScreenProtectedMaterialFromWeb_ThrowsForbiddenException()
        {
            var courseId = Guid.NewGuid();
            var creatorId = Guid.NewGuid();
            var studentId = Guid.NewGuid();
            var moduleId = Guid.NewGuid();
            var materialId = Guid.NewGuid();

            var course = Course.Create(creatorId, "Test", "CODE", StudentIdGenerationType.Auto);
            typeof(Course).GetProperty("Id")!.SetValue(course, courseId);

            var enrollment = CourseEnrollment.Create(courseId, studentId);
            enrollment.Accept(creatorId);

            var material = CourseMaterial.Create(moduleId, "exam.pdf", "/files/exam.pdf", ".pdf", 500, 1, isDownloadable: false, isScreenProtected: true);
            typeof(CourseMaterial).GetProperty("Id")!.SetValue(material, materialId);

            var courseRepoMock = new Mock<IGenericRepository<Course, Guid>>();
            courseRepoMock.Setup(r => r.GetByIdAsync(courseId, It.IsAny<CancellationToken>())).ReturnsAsync(course);
            var materialRepoMock = new Mock<IGenericRepository<CourseMaterial, Guid>>();
            materialRepoMock.Setup(r => r.GetByIdAsync(materialId, It.IsAny<CancellationToken>())).ReturnsAsync(material);

            _unitOfWorkMock.Setup(u => u.Repository<Course, Guid>()).Returns(courseRepoMock.Object);
            _unitOfWorkMock.Setup(u => u.Repository<CourseMaterial, Guid>()).Returns(materialRepoMock.Object);
            _enrollmentRepositoryMock.Setup(r => r.GetEnrollmentAsync(courseId, studentId, It.IsAny<CancellationToken>())).ReturnsAsync(enrollment);

            var webContext = new Mock<IClientDeviceContext>();
            webContext.SetupGet(c => c.ClientPlatform).Returns("Web");

            var sut = new CourseMaterialService(
                _unitOfWorkMock.Object,
                _enrollmentRepositoryMock.Object,
                _fileStorageServiceMock.Object,
                _identityServiceMock.Object,
                _auditLoggerMock.Object,
                _notificationServiceMock.Object,
                new Mock<ILogger<CourseMaterialService>>().Object,
                webContext.Object);

            Func<Task> act = () => sut.StreamContentAsync(courseId, moduleId, materialId, studentId, isInlineView: true);

            await act.Should().ThrowAsync<ForbiddenException>().WithMessage("*screen capture*");
        }

        [Fact]
        public async Task StreamContentAsync_WhenStudentViewsScreenProtectedMaterialFromElectronDesktop_Succeeds()
        {
            var courseId = Guid.NewGuid();
            var creatorId = Guid.NewGuid();
            var studentId = Guid.NewGuid();
            var moduleId = Guid.NewGuid();
            var materialId = Guid.NewGuid();

            var course = Course.Create(creatorId, "Test", "CODE", StudentIdGenerationType.Auto);
            typeof(Course).GetProperty("Id")!.SetValue(course, courseId);

            var enrollment = CourseEnrollment.Create(courseId, studentId);
            enrollment.Accept(creatorId);

            var material = CourseMaterial.Create(moduleId, "exam.pdf", "/files/exam.pdf", ".pdf", 500, 1, isDownloadable: false, isScreenProtected: true);
            typeof(CourseMaterial).GetProperty("Id")!.SetValue(material, materialId);

            var courseRepoMock = new Mock<IGenericRepository<Course, Guid>>();
            courseRepoMock.Setup(r => r.GetByIdAsync(courseId, It.IsAny<CancellationToken>())).ReturnsAsync(course);
            var materialRepoMock = new Mock<IGenericRepository<CourseMaterial, Guid>>();
            materialRepoMock.Setup(r => r.GetByIdAsync(materialId, It.IsAny<CancellationToken>())).ReturnsAsync(material);

            _unitOfWorkMock.Setup(u => u.Repository<Course, Guid>()).Returns(courseRepoMock.Object);
            _unitOfWorkMock.Setup(u => u.Repository<CourseMaterial, Guid>()).Returns(materialRepoMock.Object);
            _enrollmentRepositoryMock.Setup(r => r.GetEnrollmentAsync(courseId, studentId, It.IsAny<CancellationToken>())).ReturnsAsync(enrollment);

            using var ms = new MemoryStream(new byte[] { 1, 2, 3 });
            _fileStorageServiceMock.Setup(f => f.OpenReadStreamAsync("/files/exam.pdf", It.IsAny<CancellationToken>()))
                .ReturnsAsync(new FileStreamDownloadResult { Content = ms, FileName = "exam.pdf", ContentType = "application/pdf", Size = 3 });

            var desktopContext = new Mock<IClientDeviceContext>();
            desktopContext.SetupGet(c => c.ClientPlatform).Returns("ElectronDesktop");

            var sut = new CourseMaterialService(
                _unitOfWorkMock.Object,
                _enrollmentRepositoryMock.Object,
                _fileStorageServiceMock.Object,
                _identityServiceMock.Object,
                _auditLoggerMock.Object,
                _notificationServiceMock.Object,
                new Mock<ILogger<CourseMaterialService>>().Object,
                desktopContext.Object);

            var result = await sut.StreamContentAsync(courseId, moduleId, materialId, studentId, isInlineView: true);

            result.Should().NotBeNull();
            result.FileName.Should().Be("exam.pdf");
        }

        [Fact]
        public async Task UpdateContentRestrictionsAsync_WhenCreator_UpdatesFlagsAndSaves()
        {
            var courseId = Guid.NewGuid();
            var creatorId = Guid.NewGuid();
            var moduleId = Guid.NewGuid();
            var materialId = Guid.NewGuid();

            var course = Course.Create(creatorId, "Test", "CODE", StudentIdGenerationType.Auto);
            typeof(Course).GetProperty("Id")!.SetValue(course, courseId);

            var material = CourseMaterial.Create(moduleId, "doc.pdf", "/files/doc.pdf", ".pdf", 500, 1);
            typeof(CourseMaterial).GetProperty("Id")!.SetValue(material, materialId);

            var courseRepoMock = new Mock<IGenericRepository<Course, Guid>>();
            courseRepoMock.Setup(r => r.GetByIdAsync(courseId, It.IsAny<CancellationToken>())).ReturnsAsync(course);
            var materialRepoMock = new Mock<IGenericRepository<CourseMaterial, Guid>>();
            materialRepoMock.Setup(r => r.GetByIdForUpdateAsync(materialId, It.IsAny<CancellationToken>())).ReturnsAsync(material);

            _unitOfWorkMock.Setup(u => u.Repository<Course, Guid>()).Returns(courseRepoMock.Object);
            _unitOfWorkMock.Setup(u => u.Repository<CourseMaterial, Guid>()).Returns(materialRepoMock.Object);

            var result = await _materialService.UpdateContentRestrictionsAsync(
                courseId, moduleId, materialId, creatorId,
                new UpdateCourseMaterialRestrictionsRequest { IsDownloadable = true, IsScreenProtected = true });

            result.IsDownloadable.Should().BeTrue();
            result.IsScreenProtected.Should().BeTrue();
            _unitOfWorkMock.Verify(u => u.SaveChangesAsync(It.IsAny<CancellationToken>()), Times.Once);
        }

        #endregion
    }
}
