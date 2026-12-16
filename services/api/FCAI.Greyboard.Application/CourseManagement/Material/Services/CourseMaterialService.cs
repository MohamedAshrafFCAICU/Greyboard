using FCAI.Greyboard.Application.Abstraction.SharedKernel.Services;
using Greyboard.Application.Abstractions.Admin.Services;
using Greyboard.Application.Abstractions.CourseManagement.DTOs;
using Greyboard.Application.Abstractions.CourseManagement.Services;
using Greyboard.Application.Abstractions.UserManagement.Services;
using Greyboard.Application.Abstractions.Notifications.Services;
using INotificationService = Greyboard.Application.Abstractions.Notifications.Services.INotificationService;
using NotificationType = Greyboard.Domain.Entities.Notifications.Enums.NotificationType;
using Greyboard.Application.CourseManagement.Helpers;
using Greyboard.Application.SharedKernel.Exceptions;
using Greyboard.Domain.Entities.CourseManagement;
using Greyboard.Domain.Entities.CourseManagement.Enums;
using Greyboard.Domain.Entities.Admin.Enums;
using Greyboard.Domain.Entities.Notifications;
using Greyboard.Domain.Entities.Notifications.Enums;
using Microsoft.Extensions.Logging;
using FCAI.Greyboard.Domain.Repositories;

namespace Greyboard.Application.CourseManagement.Services;

public class CourseMaterialService : ICourseMaterialService
{
    private static readonly HashSet<string> ProtectedClientPlatforms = new(StringComparer.OrdinalIgnoreCase)
    {
        "ElectronDesktop",
        "FlutterAndroid",
        "FlutteriOS"
    };

    private readonly IUnitOfWork _unitOfWork;
    private readonly ICourseEnrollmentRepository _enrollmentRepository;
    private readonly IFileStorageService _fileStorageService;
    private readonly IIdentityService _identityService;
    private readonly IAuditLogger _auditLogger;
    private readonly INotificationService _notificationService;
    private readonly ILogger<CourseMaterialService> _logger;
    private readonly IClientDeviceContext? _clientDeviceContext;

    public CourseMaterialService(
        IUnitOfWork unitOfWork,
        ICourseEnrollmentRepository enrollmentRepository,
        IFileStorageService fileStorageService,
        IIdentityService identityService,
        IAuditLogger auditLogger,
        INotificationService notificationService,
        ILogger<CourseMaterialService> logger,
        IClientDeviceContext? clientDeviceContext = null)
    {
        _unitOfWork = unitOfWork;
        _enrollmentRepository = enrollmentRepository;
        _fileStorageService = fileStorageService;
        _identityService = identityService;
        _auditLogger = auditLogger;
        _notificationService = notificationService;
        _logger = logger;
        _clientDeviceContext = clientDeviceContext;
    }

    private async Task<string> GetUserNameAsync(Guid userId, CancellationToken cancellationToken)
    {
        try
        {
            var profile = await _identityService.GetUserProfileAsync(userId, cancellationToken);
            return $"{profile.FirstName} {profile.LastName}".Trim();
        }
        catch
        {
            return "Unknown User";
        }
    }

    public async Task<CourseMaterialResponse> AddContentAsync(Guid courseId, Guid moduleId, Guid userId, Stream fileStream, string fileName, string? contentType, bool isDownloadable = false, bool isScreenProtected = false, CancellationToken cancellationToken = default)
    {
        var course = await CourseHelper.GetCourseOrThrowAsync(_unitOfWork, courseId, cancellationToken);
        var enrollment = await CourseHelper.GetEnrollmentIfNotCreatorAsync(_enrollmentRepository, course, userId, cancellationToken);
        CourseHelper.EnsureInstructorAccess(course, userId, enrollment);

        await EnsureModuleBelongsToCourseAsync(moduleId, courseId, cancellationToken);

        var storageResult = await _fileStorageService.SaveFileAsync(
            fileStream,
            fileName,
            $"courses/{courseId}/modules/{moduleId}/materials",
            new FileStorageOptions { ContentType = contentType, GenerateUniqueName = true },
            cancellationToken);

        if (!storageResult.Success)
        {
            _logger.LogError("Failed to save file {FileName} for module {ModuleId}: {Error}", fileName, moduleId, storageResult.ErrorMessage);
            throw new BusinessRuleException("FileUploadFailed", "Failed to upload the file. Please try again.");
        }

        var fileExtension = Path.GetExtension(fileName);
        var fileSize = storageResult.Size;

        var orderIndex = await _unitOfWork.Repository<CourseMaterial, Guid>()
            .CountAsync(m => m.ModuleId == moduleId && !m.IsDeleted, cancellationToken) + 1;

        var material = CourseMaterial.Create(
            moduleId,
            fileName,
            storageResult.FilePath ?? storageResult.Url ?? string.Empty,
            fileExtension,
            fileSize,
            orderIndex,
            externalUrlContent: null,
            isDownloadable: isDownloadable,
            isScreenProtected: isScreenProtected);

        await _unitOfWork.Repository<CourseMaterial, Guid>().AddAsync(material, cancellationToken);
        await _unitOfWork.SaveChangesAsync(cancellationToken);
        
        var (notifTitle, notifMessage) = NotificationMessages.NewContent(material.FileName, course.CourseName);
        await _notificationService.CreateNotificationsForAcceptedStudentsAsync(
            courseId,
            NotificationType.NewContent,
            notifTitle,
            notifMessage,
            material.Id,
            cancellationToken);


        var userName = await GetUserNameAsync(userId, cancellationToken);
        await _auditLogger.RecordAuditLogAsync(userId, userName, AuditAction.Create, AuditEntityType.Material,
            material.Id.ToString(), $"Added course material '{material.FileName}' in course '{course.CourseName}'", cancellationToken: cancellationToken);

        return CourseMaterialResponse.FromEntity(material);
    }

    public async Task<List<CourseMaterialResponse>> GetAllContentByModuleAsync(Guid courseId, Guid moduleId, Guid userId, CancellationToken cancellationToken = default)
    {
        var course = await CourseHelper.GetCourseOrThrowAsync(_unitOfWork, courseId, cancellationToken);
        var enrollment = await CourseHelper.GetEnrollmentIfNotCreatorAsync(_enrollmentRepository, course, userId, cancellationToken);
        CourseHelper.EnsureEnrolledAccess(course, userId, enrollment);

        await EnsureModuleBelongsToCourseAsync(moduleId, courseId, cancellationToken);

        var materials = await _unitOfWork.Repository<CourseMaterial, Guid>()
            .GetAsync(m => m.ModuleId == moduleId, cancellationToken);

        return materials
            .Where(m => !m.IsDeleted)
            .OrderBy(m => m.OrderIndex)
            .Select(CourseMaterialResponse.FromEntity)
            .ToList();
    }

    public async Task<FileDownloadResult> DownloadContentAsync(Guid courseId, Guid moduleId, Guid materialId, Guid userId, CancellationToken cancellationToken = default)
    {
        var course = await CourseHelper.GetCourseOrThrowAsync(_unitOfWork, courseId, cancellationToken);
        var enrollment = await CourseHelper.GetEnrollmentIfNotCreatorAsync(_enrollmentRepository, course, userId, cancellationToken);
        CourseHelper.EnsureEnrolledAccess(course, userId, enrollment);

        var material = await GetMaterialOrThrowAsync(materialId, moduleId, cancellationToken);
        EnforceMaterialAccessRestrictions(course, userId, enrollment, material, isInlineView: false);

        var downloadResult = await _fileStorageService.DownloadFileAsync(material.FilePath, cancellationToken);

        if (downloadResult is null)
        {
            _logger.LogError("File not found on storage for material {MaterialId}, path: {FilePath}", materialId, material.FilePath);
            throw new NotFoundException("The requested file could not be found on the server.");
        }

        downloadResult.FileName = material.FileName;

        return downloadResult;
    }

    public async Task<FileStreamDownloadResult> StreamContentAsync(Guid courseId, Guid moduleId, Guid materialId, Guid userId, bool isInlineView = false, CancellationToken cancellationToken = default)
    {
        var course = await CourseHelper.GetCourseOrThrowAsync(_unitOfWork, courseId, cancellationToken);
        var enrollment = await CourseHelper.GetEnrollmentIfNotCreatorAsync(_enrollmentRepository, course, userId, cancellationToken);
        CourseHelper.EnsureEnrolledAccess(course, userId, enrollment);

        var material = await GetMaterialOrThrowAsync(materialId, moduleId, cancellationToken);
        EnforceMaterialAccessRestrictions(course, userId, enrollment, material, isInlineView);

        var streamResult = await _fileStorageService.OpenReadStreamAsync(material.FilePath, cancellationToken);

        if (streamResult is null)
        {
            _logger.LogError("File not found on storage for material {MaterialId}, path: {FilePath}", materialId, material.FilePath);
            throw new NotFoundException("The requested file could not be found on the server.");
        }

        streamResult.FileName = material.FileName;

        return streamResult;
    }

    public async Task<CourseMaterialResponse> UpdateContentRestrictionsAsync(Guid courseId, Guid moduleId, Guid materialId, Guid userId, UpdateCourseMaterialRestrictionsRequest request, CancellationToken cancellationToken = default)
    {
        var course = await CourseHelper.GetCourseOrThrowAsync(_unitOfWork, courseId, cancellationToken);
        var enrollment = await CourseHelper.GetEnrollmentIfNotCreatorAsync(_enrollmentRepository, course, userId, cancellationToken);
        CourseHelper.EnsureInstructorAccess(course, userId, enrollment);

        var material = await GetMaterialForUpdateOrThrowAsync(materialId, moduleId, cancellationToken);
        material.UpdateRestrictions(request.IsDownloadable, request.IsScreenProtected);

        await _unitOfWork.SaveChangesAsync(cancellationToken);

        var userName = await GetUserNameAsync(userId, cancellationToken);
        await _auditLogger.RecordAuditLogAsync(
            userId,
            userName,
            AuditAction.Update,
            AuditEntityType.Material,
            material.Id.ToString(),
            $"Updated restrictions for course material '{material.FileName}' in course '{course.CourseName}' (Downloadable={material.IsDownloadable}, ScreenProtected={material.IsScreenProtected})",
            cancellationToken: cancellationToken);

        return CourseMaterialResponse.FromEntity(material);
    }

    public async Task RemoveContentAsync(Guid courseId, Guid moduleId, Guid materialId, Guid userId, CancellationToken cancellationToken = default)
    {
        var course = await CourseHelper.GetCourseOrThrowAsync(_unitOfWork, courseId, cancellationToken);
        var enrollment = await CourseHelper.GetEnrollmentIfNotCreatorAsync(_enrollmentRepository, course, userId, cancellationToken);
        CourseHelper.EnsureInstructorAccess(course, userId, enrollment);

        var material = await GetMaterialForUpdateOrThrowAsync(materialId, moduleId, cancellationToken);

        material.MarkAsDeleted(userId.ToString());

        await _unitOfWork.SaveChangesAsync(cancellationToken);

        var userName = await GetUserNameAsync(userId, cancellationToken);
        await _auditLogger.RecordAuditLogAsync(userId, userName, AuditAction.Delete, AuditEntityType.Material,
            materialId.ToString(), $"Removed course material '{material.FileName}' in course '{course.CourseName}'", cancellationToken: cancellationToken);
    }

    public async Task<List<CourseMaterialResponse>> ReorderContentAsync(Guid courseId, Guid moduleId, Guid userId, ReorderCourseMaterialsRequest request, CancellationToken cancellationToken = default)
    {
        var course = await CourseHelper.GetCourseOrThrowAsync(_unitOfWork, courseId, cancellationToken);
        var enrollment = await CourseHelper.GetEnrollmentIfNotCreatorAsync(_enrollmentRepository, course, userId, cancellationToken);
        CourseHelper.EnsureInstructorAccess(course, userId, enrollment);

        await EnsureModuleBelongsToCourseAsync(moduleId, courseId, cancellationToken);

        var materials = await _unitOfWork.Repository<CourseMaterial, Guid>()
            .GetAsync(m => m.ModuleId == moduleId, cancellationToken);

        var activeMaterials = materials.Where(m => !m.IsDeleted).ToList();

        if (request.MaterialIds.Count != activeMaterials.Count)
            throw new BusinessRuleException("InvalidMaterialList", "The provided list must contain all active materials in the module.");

        var materialLookup = activeMaterials.ToDictionary(m => m.Id);
        var repo = _unitOfWork.Repository<CourseMaterial, Guid>();

        for (int i = 0; i < request.MaterialIds.Count; i++)
        {
            if (!materialLookup.TryGetValue(request.MaterialIds[i], out var material))
                throw NotFoundException.ForEntity<CourseMaterial>(request.MaterialIds[i]);

            material.SetOrderIndex(i + 1);
            repo.Update(material);
        }

        await _unitOfWork.SaveChangesAsync(cancellationToken);

        var userName = await GetUserNameAsync(userId, cancellationToken);
        await _auditLogger.RecordAuditLogAsync(userId, userName, AuditAction.Update, AuditEntityType.Material,
            moduleId.ToString(), $"Reordered course materials in course '{course.CourseName}'", cancellationToken: cancellationToken);

        return activeMaterials
            .OrderBy(m => m.OrderIndex)
            .Select(CourseMaterialResponse.FromEntity)
            .ToList();
    }

    private void EnforceMaterialAccessRestrictions(
        Course course,
        Guid userId,
        CourseEnrollment? enrollment,
        CourseMaterial material,
        bool isInlineView)
    {
        var isCreatorOrInstructor = course.CreatorId == userId ||
            (enrollment is not null &&
             enrollment.EnrollmentStatus == EnrollmentStatus.Accepted &&
             enrollment.Role == CourseRole.Instructor);

        if (isCreatorOrInstructor)
            return;

        if (!isInlineView && !material.IsDownloadable)
        {
            throw new ForbiddenException(
                "Downloading this file has been disabled by the instructor. You can only view it inside Greyboard.");
        }

        if (material.IsScreenProtected)
        {
            var platform = _clientDeviceContext?.ClientPlatform;
            if (string.IsNullOrWhiteSpace(platform) || !ProtectedClientPlatforms.Contains(platform))
            {
                throw new ForbiddenException(
                    "This content is protected against screen capture tools (Snipping Tool, OBS, etc.). Please open it using the Greyboard Desktop App or Greyboard Mobile App.");
            }
        }
    }

    private async Task EnsureModuleBelongsToCourseAsync(Guid moduleId, Guid courseId, CancellationToken cancellationToken)
    {
        var module = await _unitOfWork.Repository<MaterialModule, Guid>().GetByIdAsync(moduleId, cancellationToken);

        if (module is null || module.CourseId != courseId)
            throw NotFoundException.ForEntity<MaterialModule>(moduleId);

        if (module.IsDeleted)
            throw new BusinessRuleException("ModuleDeleted", "This module has been deleted.");
    }

    private async Task<CourseMaterial> GetMaterialOrThrowAsync(Guid materialId, Guid moduleId, CancellationToken cancellationToken)
    {
        var material = await _unitOfWork.Repository<CourseMaterial, Guid>().GetByIdAsync(materialId, cancellationToken);

        if (material is null || material.ModuleId != moduleId)
            throw NotFoundException.ForEntity<CourseMaterial>(materialId);

        if (material.IsDeleted)
            throw new BusinessRuleException("MaterialDeleted", "This content has been deleted.");

        return material;
    }

    private async Task<CourseMaterial> GetMaterialForUpdateOrThrowAsync(Guid materialId, Guid moduleId, CancellationToken cancellationToken)
    {
        var material = await _unitOfWork.Repository<CourseMaterial, Guid>().GetByIdForUpdateAsync(materialId, cancellationToken);

        if (material is null || material.ModuleId != moduleId)
            throw NotFoundException.ForEntity<CourseMaterial>(materialId);

        if (material.IsDeleted)
            throw new BusinessRuleException("MaterialDeleted", "This content has been deleted.");

        return material;
    }
}
