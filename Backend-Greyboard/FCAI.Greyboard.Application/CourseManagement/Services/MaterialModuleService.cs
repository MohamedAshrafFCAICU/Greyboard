using Greyboard.Application.Abstractions.CourseManagement.DTOs;
using Greyboard.Application.Abstractions.CourseManagement.Services;
using Greyboard.Application.SharedKernel.Exceptions;
using Greyboard.Domain.Entities.CourseManagement;
using Greyboard.Domain.Entities.CourseManagement.Enums;
using Greyboard.Domain.SharedKernel.Interfaces;
using Microsoft.Extensions.Logging;

namespace Greyboard.Application.CourseManagement.Services;

public class MaterialModuleService : IMaterialModuleService
{
    private readonly IUnitOfWork _unitOfWork;
    private readonly ICourseEnrollmentRepository _enrollmentRepository;
    private readonly ILogger<MaterialModuleService> _logger;

    public MaterialModuleService(
        IUnitOfWork unitOfWork,
        ICourseEnrollmentRepository enrollmentRepository,
        ILogger<MaterialModuleService> logger)
    {
        _unitOfWork = unitOfWork;
        _enrollmentRepository = enrollmentRepository;
        _logger = logger;
    }

    public async Task<MaterialModuleResponse> CreateModuleAsync(Guid courseId, Guid userId, CreateOrUpdateMaterialModuleRequest request, CancellationToken cancellationToken = default)
    {
        var course = await GetCourseOrThrowAsync(courseId, cancellationToken);
        EnsureInstructorAccess(course, userId, await GetEnrollmentIfNotCreatorAsync(course, userId, cancellationToken));

        var orderIndex = await _unitOfWork.Repository<MaterialModule, Guid>()
            .CountAsync(m => m.CourseId == courseId, cancellationToken) + 1;

        var module = MaterialModule.Create(courseId, request.Name, orderIndex, request.Description);

        await _unitOfWork.Repository<MaterialModule, Guid>().AddAsync(module, cancellationToken);
        await _unitOfWork.SaveChangesAsync(cancellationToken);

        return MaterialModuleResponse.FromEntity(module);
    }

    public async Task<MaterialModuleResponse> GetModuleByIdAsync(Guid courseId, Guid moduleId, Guid userId, CancellationToken cancellationToken = default)
    {
        var course = await GetCourseOrThrowAsync(courseId, cancellationToken);
        EnsureEnrolledAccess(course, userId, await GetEnrollmentIfNotCreatorAsync(course, userId, cancellationToken));

        var module = await GetModuleOrThrowAsync(moduleId, courseId, cancellationToken);

        return MaterialModuleResponse.FromEntity(module);
    }

    public async Task<List<MaterialModuleResponse>> GetAllModulesAsync(Guid courseId, Guid userId, CancellationToken cancellationToken = default)
    {
        var course = await GetCourseOrThrowAsync(courseId, cancellationToken);
        EnsureEnrolledAccess(course, userId, await GetEnrollmentIfNotCreatorAsync(course, userId, cancellationToken));

        var modules = await _unitOfWork.Repository<MaterialModule, Guid>()
            .GetAsync(m => m.CourseId == courseId, cancellationToken);

        return modules
            .OrderBy(m => m.OrderIndex)
            .Select(MaterialModuleResponse.FromEntity)
            .ToList();
    }

    public async Task<MaterialModuleResponse> UpdateModuleAsync(Guid courseId, Guid moduleId, Guid userId, CreateOrUpdateMaterialModuleRequest request, CancellationToken cancellationToken = default)
    {
        var course = await GetCourseOrThrowAsync(courseId, cancellationToken);
        EnsureInstructorAccess(course, userId, await GetEnrollmentIfNotCreatorAsync(course, userId, cancellationToken));

        var module = await GetModuleForUpdateOrThrowAsync(moduleId, courseId, cancellationToken);

        module.Update(request.Name, request.Description);

        await _unitOfWork.SaveChangesAsync(cancellationToken);

        return MaterialModuleResponse.FromEntity(module);
    }

    public async Task DeleteModuleAsync(Guid courseId, Guid moduleId, Guid userId, CancellationToken cancellationToken = default)
    {
        var course = await GetCourseOrThrowAsync(courseId, cancellationToken);
        EnsureInstructorAccess(course, userId, await GetEnrollmentIfNotCreatorAsync(course, userId, cancellationToken));

        var module = await GetModuleForUpdateOrThrowAsync(moduleId, courseId, cancellationToken);

        module.MarkAsDeleted(userId.ToString());

        await _unitOfWork.SaveChangesAsync(cancellationToken);
    }

    public async Task<List<MaterialModuleResponse>> ReorderModulesAsync(Guid courseId, Guid userId, ReorderMaterialModulesRequest request, CancellationToken cancellationToken = default)
    {
        var course = await GetCourseOrThrowAsync(courseId, cancellationToken);
        EnsureInstructorAccess(course, userId, await GetEnrollmentIfNotCreatorAsync(course, userId, cancellationToken));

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

        return activeModules
            .OrderBy(m => m.OrderIndex)
            .Select(MaterialModuleResponse.FromEntity)
            .ToList();
    }

    private async Task<Course> GetCourseOrThrowAsync(Guid courseId, CancellationToken cancellationToken)
    {
        var course = await _unitOfWork.Repository<Course, Guid>().GetByIdAsync(courseId, cancellationToken);

        if (course is null)
            throw NotFoundException.ForEntity<Course>(courseId);

        if (course.IsDeleted)
            throw new BusinessRuleException("CourseDeleted", "This course has been deleted.");

        return course;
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

    private async Task<CourseEnrollment?> GetEnrollmentIfNotCreatorAsync(Course course, Guid userId, CancellationToken cancellationToken)
    {
        if (course.CreatorId == userId)
            return null;

        return await _enrollmentRepository.GetEnrollmentAsync(course.Id, userId, cancellationToken);
    }

    private static void EnsureInstructorAccess(Course course, Guid userId, CourseEnrollment? enrollment)
    {
        if (course.CreatorId == userId)
            return;

        if (enrollment is null || enrollment.EnrollmentStatus != EnrollmentStatus.Accepted || enrollment.Role != CourseRole.Instructor)
            throw new ForbiddenException("Only instructors can manage modules in this course.");
    }

    private static void EnsureEnrolledAccess(Course course, Guid userId, CourseEnrollment? enrollment)
    {
        if (course.CreatorId == userId)
            return;

        if (enrollment is null || enrollment.EnrollmentStatus != EnrollmentStatus.Accepted)
            throw new ForbiddenException("You do not have permission to access this course.");
    }
}
