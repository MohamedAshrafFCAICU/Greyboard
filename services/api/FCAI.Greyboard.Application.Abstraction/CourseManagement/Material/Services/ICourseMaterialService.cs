using FCAI.Greyboard.Application.Abstraction.SharedKernel.Services;
using Greyboard.Application.Abstractions.CourseManagement.DTOs;

namespace Greyboard.Application.Abstractions.CourseManagement.Services;

public interface ICourseMaterialService
{
    Task<CourseMaterialResponse> AddContentAsync(Guid courseId, Guid moduleId, Guid userId, Stream fileStream, string fileName, string? contentType, CancellationToken cancellationToken = default);
    Task<List<CourseMaterialResponse>> GetAllContentByModuleAsync(Guid courseId, Guid moduleId, Guid userId, CancellationToken cancellationToken = default);
    Task<FileDownloadResult> DownloadContentAsync(Guid courseId, Guid moduleId, Guid materialId, Guid userId, CancellationToken cancellationToken = default);
    Task<FileStreamDownloadResult> StreamContentAsync(Guid courseId, Guid moduleId, Guid materialId, Guid userId, CancellationToken cancellationToken = default);
    Task RemoveContentAsync(Guid courseId, Guid moduleId, Guid materialId, Guid userId, CancellationToken cancellationToken = default);
    Task<List<CourseMaterialResponse>> ReorderContentAsync(Guid courseId, Guid moduleId, Guid userId, ReorderCourseMaterialsRequest request, CancellationToken cancellationToken = default);
}
