using Greyboard.Application.Abstractions.CourseManagement.DTOs;

namespace Greyboard.Application.Abstractions.CourseManagement.Services;

public interface IMaterialModuleService
{
    Task<MaterialModuleResponse> CreateModuleAsync(Guid courseId, Guid userId, CreateOrUpdateMaterialModuleRequest request, CancellationToken cancellationToken = default);
    Task<MaterialModuleResponse> GetModuleByIdAsync(Guid courseId, Guid moduleId, Guid userId, CancellationToken cancellationToken = default);
    Task<List<MaterialModuleResponse>> GetAllModulesAsync(Guid courseId, Guid userId, CancellationToken cancellationToken = default);
    Task<List<MaterialModuleWithContentResponse>> GetAllModulesWithContentAsync(Guid courseId, Guid userId, CancellationToken cancellationToken = default);
    Task<MaterialModuleResponse> UpdateModuleAsync(Guid courseId, Guid moduleId, Guid userId, CreateOrUpdateMaterialModuleRequest request, CancellationToken cancellationToken = default);
    Task DeleteModuleAsync(Guid courseId, Guid moduleId, Guid userId, CancellationToken cancellationToken = default);
    Task<List<MaterialModuleResponse>> ReorderModulesAsync(Guid courseId, Guid userId, ReorderMaterialModulesRequest request, CancellationToken cancellationToken = default);
}
