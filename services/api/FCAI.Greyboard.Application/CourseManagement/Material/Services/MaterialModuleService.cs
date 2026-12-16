using Greyboard.Application.Abstractions.Admin.Services;
using Greyboard.Application.Abstractions.CourseManagement.DTOs;
using Greyboard.Application.Abstractions.CourseManagement.Services;
using Greyboard.Application.Abstractions.UserManagement.Services;
using Greyboard.Application.CourseManagement.Helpers;
using Greyboard.Application.SharedKernel.Exceptions;
using Greyboard.Domain.Entities.CourseManagement;
using Greyboard.Domain.Entities.CourseManagement.Enums;
using Greyboard.Domain.Entities.Admin.Enums;
using Microsoft.Extensions.Logging;
using FCAI.Greyboard.Domain.Repositories;

namespace Greyboard.Application.CourseManagement.Services;

public class MaterialModuleService : IMaterialModuleService
{
    private readonly IUnitOfWork _unitOfWork;
    private readonly ICourseEnrollmentRepository _enrollmentRepository;
    private readonly IIdentityService _identityService;
    private readonly IAuditLogger _auditLogger;
    private readonly ILogger<MaterialModuleService> _logger;

    public MaterialModuleService(
        IUnitOfWork unitOfWork,
        ICourseEnrollmentRepository enrollmentRepository,
        IIdentityService identityService,
        IAuditLogger auditLogger,
        ILogger<MaterialModuleService> logger)
    {
        _unitOfWork = unitOfWork;
        _enrollmentRepository = enrollmentRepository;
        _identityService = identityService;
        _auditLogger = auditLogger;
        _logger = logger;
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

    public async Task<MaterialModuleResponse> CreateModuleAsync(Guid courseId, Guid userId, CreateOrUpdateMaterialModuleRequest request, CancellationToken cancellationToken = default)
    {
        var course = await CourseHelper.GetCourseOrThrowAsync(_unitOfWork, courseId, cancellationToken);
        var enrollment = await CourseHelper.GetEnrollmentIfNotCreatorAsync(_enrollmentRepository, course, userId, cancellationToken);
        CourseHelper.EnsureInstructorAccess(course, userId, enrollment);

        var orderIndex = await _unitOfWork.Repository<MaterialModule, Guid>()
            .CountAsync(m => m.CourseId == courseId && !m.IsDeleted, cancellationToken) + 1;

        var module = MaterialModule.Create(courseId, request.Name, orderIndex, request.Description);

        await _unitOfWork.Repository<MaterialModule, Guid>().AddAsync(module, cancellationToken);
        await _unitOfWork.SaveChangesAsync(cancellationToken);

        var userName = await GetUserNameAsync(userId, cancellationToken);
        await _auditLogger.RecordAuditLogAsync(userId, userName, AuditAction.Create, AuditEntityType.Material,
            module.Id.ToString(), $"Created material module '{module.Name}' in course '{course.CourseName}'", cancellationToken: cancellationToken);

        return MaterialModuleResponse.FromEntity(module);
    }

    public async Task<MaterialModuleResponse> GetModuleByIdAsync(Guid courseId, Guid moduleId, Guid userId, CancellationToken cancellationToken = default)
    {
        var course = await CourseHelper.GetCourseOrThrowAsync(_unitOfWork, courseId, cancellationToken);
        var enrollment = await CourseHelper.GetEnrollmentIfNotCreatorAsync(_enrollmentRepository, course, userId, cancellationToken);
        CourseHelper.EnsureEnrolledAccess(course, userId, enrollment);

        var module = await GetModuleOrThrowAsync(moduleId, courseId, cancellationToken);

        return MaterialModuleResponse.FromEntity(module);
    }

    public async Task<List<MaterialModuleResponse>> GetAllModulesAsync(Guid courseId, Guid userId, CancellationToken cancellationToken = default)
    {
        var course = await CourseHelper.GetCourseOrThrowAsync(_unitOfWork, courseId, cancellationToken);
        var enrollment = await CourseHelper.GetEnrollmentIfNotCreatorAsync(_enrollmentRepository, course, userId, cancellationToken);
        CourseHelper.EnsureEnrolledAccess(course, userId, enrollment);

        var modules = await _unitOfWork.Repository<MaterialModule, Guid>()
            .GetAsync(m => m.CourseId == courseId && !m.IsDeleted, cancellationToken);

        return modules
            .Where(m => !m.IsDeleted)
            .OrderBy(m => m.OrderIndex)
            .Select(MaterialModuleResponse.FromEntity)
            .ToList();
    }

    public async Task<List<MaterialModuleWithContentResponse>> GetAllModulesWithContentAsync(Guid courseId, Guid userId, CancellationToken cancellationToken = default)
    {
        var course = await CourseHelper.GetCourseOrThrowAsync(_unitOfWork, courseId, cancellationToken);
        var enrollment = await CourseHelper.GetEnrollmentIfNotCreatorAsync(_enrollmentRepository, course, userId, cancellationToken);
        CourseHelper.EnsureEnrolledAccess(course, userId, enrollment);

        var modules = await _unitOfWork.Repository<MaterialModule, Guid>()
            .GetAsync(m => m.CourseId == courseId, cancellationToken, m => m.Materials);

        return modules
            .Where(m => !m.IsDeleted)
            .OrderBy(m => m.OrderIndex)
            .Select(MaterialModuleWithContentResponse.FromEntity)
            .ToList();
    }

    public async Task<MaterialModuleResponse> UpdateModuleAsync(Guid courseId, Guid moduleId, Guid userId, CreateOrUpdateMaterialModuleRequest request, CancellationToken cancellationToken = default)
    {
        var course = await CourseHelper.GetCourseOrThrowAsync(_unitOfWork, courseId, cancellationToken);
        var enrollment = await CourseHelper.GetEnrollmentIfNotCreatorAsync(_enrollmentRepository, course, userId, cancellationToken);
        CourseHelper.EnsureInstructorAccess(course, userId, enrollment);

        var module = await GetModuleForUpdateOrThrowAsync(moduleId, courseId, cancellationToken);

        module.Update(request.Name, request.Description);

        await _unitOfWork.SaveChangesAsync(cancellationToken);

        var userName = await GetUserNameAsync(userId, cancellationToken);
        await _auditLogger.RecordAuditLogAsync(userId, userName, AuditAction.Update, AuditEntityType.Material,
            module.Id.ToString(), $"Updated material module '{module.Name}' in course '{course.CourseName}'", cancellationToken: cancellationToken);

        return MaterialModuleResponse.FromEntity(module);
    }

    public async Task DeleteModuleAsync(Guid courseId, Guid moduleId, Guid userId, CancellationToken cancellationToken = default)
    {
        var course = await CourseHelper.GetCourseOrThrowAsync(_unitOfWork, courseId, cancellationToken);
        var enrollment = await CourseHelper.GetEnrollmentIfNotCreatorAsync(_enrollmentRepository, course, userId, cancellationToken);
        CourseHelper.EnsureInstructorAccess(course, userId, enrollment);

        var module = await GetModuleForUpdateOrThrowAsync(moduleId, courseId, cancellationToken);

        module.MarkAsDeleted(userId.ToString());

        await _unitOfWork.SaveChangesAsync(cancellationToken);

        var userName = await GetUserNameAsync(userId, cancellationToken);
        await _auditLogger.RecordAuditLogAsync(userId, userName, AuditAction.Delete, AuditEntityType.Material,
            moduleId.ToString(), $"Deleted material module '{module.Name}' in course '{course.CourseName}'", cancellationToken: cancellationToken);
    }

    public async Task<List<MaterialModuleResponse>> ReorderModulesAsync(Guid courseId, Guid userId, ReorderMaterialModulesRequest request, CancellationToken cancellationToken = default)
    {
        var course = await CourseHelper.GetCourseOrThrowAsync(_unitOfWork, courseId, cancellationToken);
        var enrollment = await CourseHelper.GetEnrollmentIfNotCreatorAsync(_enrollmentRepository, course, userId, cancellationToken);
        CourseHelper.EnsureInstructorAccess(course, userId, enrollment);

        var modules = await _unitOfWork.Repository<MaterialModule, Guid>()
            .GetAsync(m => m.CourseId == courseId, cancellationToken);

        var activeModules = modules.Where(m => !m.IsDeleted).ToList();

        if (request.ModuleIds.Count != activeModules.Count)
            throw new BusinessRuleException("InvalidModuleList", "The provided list must contain all active modules in the course.");

        var moduleLookup = activeModules.ToDictionary(m => m.Id);
        var repo = _unitOfWork.Repository<MaterialModule, Guid>();

        for (int i = 0; i < request.ModuleIds.Count; i++)
        {
            if (!moduleLookup.TryGetValue(request.ModuleIds[i], out var module))
                throw NotFoundException.ForEntity<MaterialModule>(request.ModuleIds[i]);

            module.SetOrderIndex(i + 1);
            repo.Update(module);
        }

        await _unitOfWork.SaveChangesAsync(cancellationToken);

        var userName = await GetUserNameAsync(userId, cancellationToken);
        await _auditLogger.RecordAuditLogAsync(userId, userName, AuditAction.Update, AuditEntityType.Material,
            courseId.ToString(), $"Reordered material modules in course '{course.CourseName}'", cancellationToken: cancellationToken);

        return activeModules
            .OrderBy(m => m.OrderIndex)
            .Select(MaterialModuleResponse.FromEntity)
            .ToList();
    }

    private async Task<MaterialModule> GetModuleOrThrowAsync(Guid moduleId, Guid courseId, CancellationToken cancellationToken)
    {
        var module = await _unitOfWork.Repository<MaterialModule, Guid>().GetByIdAsync(moduleId, cancellationToken);

        if (module is null || module.CourseId != courseId)
            throw NotFoundException.ForEntity<MaterialModule>(moduleId);

        if (module.IsDeleted)
            throw new BusinessRuleException("ModuleDeleted", "This module has been deleted.");

        return module;
    }

    private async Task<MaterialModule> GetModuleForUpdateOrThrowAsync(Guid moduleId, Guid courseId, CancellationToken cancellationToken)
    {
        var module = await _unitOfWork.Repository<MaterialModule, Guid>().GetByIdForUpdateAsync(moduleId, cancellationToken);

        if (module is null || module.CourseId != courseId)
            throw NotFoundException.ForEntity<MaterialModule>(moduleId);

        if (module.IsDeleted)
            throw new BusinessRuleException("ModuleDeleted", "This module has been deleted.");

        return module;
    }
}
