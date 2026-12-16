using Greyboard.Application.Abstractions.CourseManagement.DTOs;
using Greyboard.Application.Abstractions.SharedKernel.DTOs;

namespace Greyboard.Application.Abstractions.CourseManagement.Services;

public interface ICourseService
{
    Task<CreateCourseResponse> CreateCourseAsync(Guid userId, CreateOrUpdateCourseRequest request, Stream? coverImageStream = null, string? coverImageFileName = null, string? coverImageContentType = null, CancellationToken cancellationToken = default);
    Task<GetCourseResponse> GetCourseByIdAsync(Guid courseId, Guid userId, CancellationToken cancellationToken = default);
    Task<GetCourseResponse> UpdateCourseByIdAsync(Guid courseId, Guid userId, CreateOrUpdateCourseRequest request, Stream? coverImageStream = null, string? coverImageFileName = null, string? coverImageContentType = null, CancellationToken cancellationToken = default);
    Task<GetCourseResponse> ArchiveCourseAsync(Guid courseId, Guid userId, CancellationToken cancellationToken = default);
    Task<GetCourseResponse> UnarchiveCourseAsync(Guid courseId, Guid userId, CancellationToken cancellationToken = default);
    Task LeaveCourseAsync(Guid courseId, Guid userId, CancellationToken cancellationToken = default);
    Task DeleteCourseAsync(Guid courseId, Guid userId, CancellationToken cancellationToken = default);
    Task DeleteCourseAsync(Guid courseId, Guid userId, DeleteCourseOptionsRequest options, CancellationToken cancellationToken = default);
    Task<List<CourseListItemResponse>> GetEnrolledCoursesAsync(Guid userId, string? search = null, CancellationToken cancellationToken = default);
    Task<PaginatedResponse<CourseListItemResponse>> GetAllPublicCoursesAsync(Guid userId, string? search, int pageIndex, int pageSize, CancellationToken cancellationToken = default);
    Task<List<CourseListItemResponse>> GetArchivedCoursesAsync(Guid userId, string? search = null, CancellationToken cancellationToken = default);
    Task<JoinCourseResponse> JoinCourseAsync(Guid userId, JoinCourseRequest request, CancellationToken cancellationToken = default);
}
