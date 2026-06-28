using FCAI.Greyboard.Application.Abstraction.SharedKernel.Services;
using Greyboard.Application.Abstractions.Announcement.DTOs;

namespace Greyboard.Application.Abstractions.Announcement.Services;

public interface IAnnouncementService
{
    // Announcement CRUD
    Task<AnnouncementDetailResponse> CreateAnnouncementAsync(
        Guid courseId, Guid userId, CreateAnnouncementRequest request,
        List<(Stream Stream, string FileName, string? ContentType)> attachments,
        CancellationToken cancellationToken = default);

    Task<AnnouncementDetailResponse> UpdateAnnouncementAsync(
        Guid courseId, Guid announcementId, Guid userId, UpdateAnnouncementRequest request,
        List<(Stream Stream, string FileName, string? ContentType)>? newAttachments,
        CancellationToken cancellationToken = default);

    Task DeleteAnnouncementAsync(Guid courseId, Guid announcementId, Guid userId, CancellationToken cancellationToken = default);

    Task<List<AnnouncementListItemResponse>> GetAllAnnouncementsAsync(Guid courseId, Guid userId, CancellationToken cancellationToken = default);

    Task<AnnouncementDetailResponse> GetAnnouncementByIdAsync(Guid courseId, Guid announcementId, Guid userId, CancellationToken cancellationToken = default);

    Task<FileDownloadResult> DownloadAttachmentAsync(Guid courseId, Guid announcementId, Guid attachmentId, Guid userId, CancellationToken cancellationToken = default);

    // Comments
    Task<AnnouncementCommentResponse> AddCommentAsync(Guid courseId, Guid announcementId, Guid userId,
        CreateCommentRequest request, CancellationToken cancellationToken = default);

    Task<AnnouncementCommentResponse> UpdateCommentAsync(Guid courseId, Guid announcementId, Guid commentId,
        Guid userId, UpdateCommentRequest request, CancellationToken cancellationToken = default);

    Task DeleteCommentAsync(Guid courseId, Guid announcementId, Guid commentId, Guid userId, CancellationToken cancellationToken = default);

    Task<List<AnnouncementCommentResponse>> GetCommentsAsync(Guid courseId, Guid announcementId, Guid userId, CancellationToken cancellationToken = default);

    Task PinCommentAsync(Guid courseId, Guid announcementId, Guid commentId, Guid userId, CancellationToken cancellationToken = default);

    Task UnpinCommentAsync(Guid courseId, Guid announcementId, Guid commentId, Guid userId, CancellationToken cancellationToken = default);
}
