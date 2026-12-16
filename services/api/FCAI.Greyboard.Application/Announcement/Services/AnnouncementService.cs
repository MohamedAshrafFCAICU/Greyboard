using FCAI.Greyboard.Application.Abstraction.SharedKernel.Services;
using Greyboard.Application.Abstractions.Admin.Services;
using Greyboard.Application.Abstractions.Announcement.DTOs;
using Greyboard.Application.Abstractions.Announcement.Services;
using Greyboard.Application.Abstractions.Notifications.Services;
using INotificationService = Greyboard.Application.Abstractions.Notifications.Services.INotificationService;
using Greyboard.Application.Abstractions.UserManagement.Services;
using Greyboard.Application.CourseManagement.Helpers;
using Greyboard.Application.SharedKernel.Exceptions;
using Greyboard.Domain.Entities.Announcement;
using Greyboard.Domain.Entities.Notifications;
using NotificationType = Greyboard.Domain.Entities.Notifications.Enums.NotificationType;
using Greyboard.Domain.Entities.CourseManagement;
using Greyboard.Domain.Entities.CourseManagement.Enums;
using Greyboard.Domain.Entities.Admin.Enums;
using Greyboard.Domain.SharedKernel.Specifications;
using Microsoft.Extensions.Logging;
using AnnouncementEntity = Greyboard.Domain.Entities.Announcement.Announcement;
using FCAI.Greyboard.Domain.Repositories;


namespace Greyboard.Application.Announcement.Services;

public class AnnouncementService : IAnnouncementService
{
    private readonly IUnitOfWork _unitOfWork;
    private readonly ICourseEnrollmentRepository _enrollmentRepository;
    private readonly IFileStorageService _fileStorageService;
    private readonly IIdentityService _identityService;
    private readonly INotificationService _notificationService;
    private readonly IAuditLogger _auditLogger;
    private readonly ILogger<AnnouncementService> _logger;

    public AnnouncementService(
        IUnitOfWork unitOfWork,
        ICourseEnrollmentRepository enrollmentRepository,
        IFileStorageService fileStorageService,
        IIdentityService identityService,
        IAuditLogger auditLogger,
        INotificationService notificationService,
        ILogger<AnnouncementService> logger)
    {
        _unitOfWork = unitOfWork;
        _enrollmentRepository = enrollmentRepository;
        _fileStorageService = fileStorageService;
        _identityService = identityService;
        _notificationService = notificationService;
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

    #region Announcement CRUD

    public async Task<AnnouncementDetailResponse> CreateAnnouncementAsync(
        Guid courseId, Guid userId, CreateAnnouncementRequest request,
        List<(Stream Stream, string FileName, string? ContentType)> attachments,
        CancellationToken cancellationToken = default)
    {
        var course = await CourseHelper.GetCourseOrThrowAsync(_unitOfWork, courseId, cancellationToken);
        var enrollment = await CourseHelper.GetEnrollmentIfNotCreatorAsync(_enrollmentRepository, course, userId, cancellationToken);
        CourseHelper.EnsureCreatorOrInstructorAccess(course, userId, enrollment);

        var announcement = AnnouncementEntity.Create(
            courseId,
            userId,
            request.Title,
            request.Content,
            request.IsPinned,
            request.AllowComments);

        await _unitOfWork.Repository<AnnouncementEntity, Guid>().AddAsync(announcement, cancellationToken);

        if (attachments is { Count: > 0 })
        {
            await UploadAndCreateAttachmentsAsync(announcement.Id, courseId, attachments, cancellationToken);
        }

        await _unitOfWork.SaveChangesAsync(cancellationToken);

        var (notifTitle, notifMessage) = NotificationMessages.NewAnnouncement(course.CourseName);
        await _notificationService.CreateNotificationsForAcceptedStudentsAsync(
            courseId,
            NotificationType.NewAnnouncement,
            notifTitle,
            notifMessage,
            announcement.Id,
            cancellationToken);

        var userName = await GetUserNameAsync(userId, cancellationToken);
        await _auditLogger.RecordAuditLogAsync(userId, userName, AuditAction.Create, AuditEntityType.Announcement,
            announcement.Id.ToString(), $"Created announcement '{announcement.Title}' in course '{course.CourseName}'", cancellationToken: cancellationToken);

        return await GetAnnouncementDetailAsync(announcement.Id, courseId, cancellationToken);
    }

    public async Task<AnnouncementDetailResponse> UpdateAnnouncementAsync(
        Guid courseId, Guid announcementId, Guid userId, UpdateAnnouncementRequest request,
        List<(Stream Stream, string FileName, string? ContentType)>? newAttachments,
        CancellationToken cancellationToken = default)
    {
        var course = await CourseHelper.GetCourseOrThrowAsync(_unitOfWork, courseId, cancellationToken);
        var enrollment = await CourseHelper.GetEnrollmentIfNotCreatorAsync(_enrollmentRepository, course, userId, cancellationToken);
        CourseHelper.EnsureCreatorOrInstructorAccess(course, userId, enrollment);

        var announcement = await GetAnnouncementForUpdateOrThrowAsync(announcementId, courseId, cancellationToken);
        EnsureAnnouncementOwnerOrCourseCreator(course, announcement, userId, enrollment, "edit");

        announcement.UpdateDetails(
            request.Title,
            request.Content,
            request.IsPinned,
            request.AllowComments);

        if (request.RemoveAttachmentIds is { Count: > 0 })
        {
            await RemoveAttachmentsAsync(announcementId, request.RemoveAttachmentIds, userId, cancellationToken);
        }

        if (newAttachments is { Count: > 0 })
        {
            await UploadAndCreateAttachmentsAsync(announcementId, courseId, newAttachments, cancellationToken);
        }

        await _unitOfWork.SaveChangesAsync(cancellationToken);

        var userName = await GetUserNameAsync(userId, cancellationToken);
        await _auditLogger.RecordAuditLogAsync(userId, userName, AuditAction.Update, AuditEntityType.Announcement,
            announcementId.ToString(), $"Updated announcement '{announcement.Title}' in course '{course.CourseName}'", cancellationToken: cancellationToken);

        return await GetAnnouncementDetailAsync(announcementId, courseId, cancellationToken);
    }

    public async Task DeleteAnnouncementAsync(Guid courseId, Guid announcementId, Guid userId, CancellationToken cancellationToken = default)
    {
        var course = await CourseHelper.GetCourseOrThrowAsync(_unitOfWork, courseId, cancellationToken);
        var enrollment = await CourseHelper.GetEnrollmentIfNotCreatorAsync(_enrollmentRepository, course, userId, cancellationToken);
        CourseHelper.EnsureCreatorOrInstructorAccess(course, userId, enrollment);

        var announcement = await GetAnnouncementForUpdateOrThrowAsync(announcementId, courseId, cancellationToken);
        EnsureAnnouncementOwnerOrCourseCreator(course, announcement, userId, enrollment, "delete");

        announcement.MarkAsDeleted(userId.ToString());

        await _unitOfWork.SaveChangesAsync(cancellationToken);

        var userName = await GetUserNameAsync(userId, cancellationToken);
        await _auditLogger.RecordAuditLogAsync(userId, userName, AuditAction.Delete, AuditEntityType.Announcement,
            announcementId.ToString(), $"Deleted announcement '{announcement.Title}' in course '{course.CourseName}'", cancellationToken: cancellationToken);
    }

    public async Task<List<AnnouncementListItemResponse>> GetAllAnnouncementsAsync(Guid courseId, Guid userId, CancellationToken cancellationToken = default)
    {
        var course = await CourseHelper.GetCourseOrThrowAsync(_unitOfWork, courseId, cancellationToken);
        var enrollment = await CourseHelper.GetEnrollmentIfNotCreatorAsync(_enrollmentRepository, course, userId, cancellationToken);
        CourseHelper.EnsureEnrolledAccess(course, userId, enrollment);

        var announcements = await _unitOfWork.Repository<AnnouncementEntity, Guid>()
            .GetAsync(
                a => a.CourseId == courseId,
                cancellationToken,
                a => a.Attachments,
                a => a.Comments);

        var userNameMap = await GetUserNameMapAsync(courseId, course.CreatorId, cancellationToken);

        return announcements
            .Where(a => !a.IsDeleted)
            .OrderByDescending(a => a.IsPinned)
            .ThenByDescending(a => a.CreatedOn)
            .Select(a =>
            {
                var creatorName = userNameMap.TryGetValue(a.CreatedByUserId, out var name) ? name : "Unknown User";
                return AnnouncementListItemResponse.FromEntity(a, creatorName);
            })
            .ToList();
    }

    public async Task<AnnouncementDetailResponse> GetAnnouncementByIdAsync(Guid courseId, Guid announcementId, Guid userId, CancellationToken cancellationToken = default)
    {
        var course = await CourseHelper.GetCourseOrThrowAsync(_unitOfWork, courseId, cancellationToken);
        var enrollment = await CourseHelper.GetEnrollmentIfNotCreatorAsync(_enrollmentRepository, course, userId, cancellationToken);
        CourseHelper.EnsureEnrolledAccess(course, userId, enrollment);

        return await GetAnnouncementDetailAsync(announcementId, courseId, cancellationToken);
    }

    public async Task<FileDownloadResult> DownloadAttachmentAsync(Guid courseId, Guid announcementId, Guid attachmentId, Guid userId, CancellationToken cancellationToken = default)
    {
        var course = await CourseHelper.GetCourseOrThrowAsync(_unitOfWork, courseId, cancellationToken);
        var enrollment = await CourseHelper.GetEnrollmentIfNotCreatorAsync(_enrollmentRepository, course, userId, cancellationToken);
        CourseHelper.EnsureEnrolledAccess(course, userId, enrollment);

        await GetAnnouncementOrThrowAsync(announcementId, courseId, cancellationToken);

        var attachment = await _unitOfWork.Repository<AnnouncementAttachment, Guid>()
            .GetByIdAsync(attachmentId, cancellationToken);

        if (attachment is null || attachment.AnnouncementId != announcementId || attachment.IsDeleted)
            throw NotFoundException.ForEntity<AnnouncementAttachment>(attachmentId);

        var downloadResult = await _fileStorageService.DownloadFileAsync(attachment.File.FilePath, cancellationToken);

        if (downloadResult is null)
            throw new NotFoundException("The requested attachment could not be found.");

        return downloadResult;
    }

    #endregion

    #region Comments

    public async Task<AnnouncementCommentResponse> AddCommentAsync(Guid courseId, Guid announcementId, Guid userId,
        CreateCommentRequest request, CancellationToken cancellationToken = default)
    {
        var course = await CourseHelper.GetCourseOrThrowAsync(_unitOfWork, courseId, cancellationToken);
        var enrollment = await CourseHelper.GetEnrollmentIfNotCreatorAsync(_enrollmentRepository, course, userId, cancellationToken);
        CourseHelper.EnsureEnrolledAccess(course, userId, enrollment);

        var announcement = await GetAnnouncementForUpdateOrThrowAsync(announcementId, courseId, cancellationToken);

        if (!announcement.AllowComments)
            throw new BusinessRuleException("CommentsNotAllowed", "Comments are disabled for this announcement.");

        Guid? parentCommentAuthorId = null;
        if (request.ParentCommentId.HasValue)
        {
            var parentComment = await _unitOfWork.Repository<AnnouncementComment, Guid>()
                .GetByIdAsync(request.ParentCommentId.Value, cancellationToken);

            if (parentComment is null || parentComment.AnnouncementId != announcementId || parentComment.IsDeleted)
                throw new NotFoundException("Parent comment was not found.");

            parentCommentAuthorId = parentComment.UserId;
        }

        var comment = AnnouncementComment.Create(
            announcementId,
            userId,
            request.Content,
            request.ParentCommentId);

        await _unitOfWork.Repository<AnnouncementComment, Guid>().AddAsync(comment, cancellationToken);
        await _unitOfWork.SaveChangesAsync(cancellationToken);

        await NotifyAnnouncementCommentRecipientsAsync(
            courseId,
            course.CourseName,
            announcement,
            userId,
            parentCommentAuthorId,
            cancellationToken);

        var userName = await GetUserNameAsync(userId, cancellationToken);
        await _auditLogger.RecordAuditLogAsync(userId, userName, AuditAction.Create, AuditEntityType.Announcement,
            comment.Id.ToString(), $"Added comment to announcement '{announcement.Title}' in course '{course.CourseName}'", cancellationToken: cancellationToken);

        var commenterName = await GetSingleUserNameAsync(userId, course.CreatorId, cancellationToken);

        return new AnnouncementCommentResponse
        {
            Id = comment.Id,
            AnnouncementId = comment.AnnouncementId,
            UserId = comment.UserId,
            CreatedByName = commenterName,
            ParentCommentId = comment.ParentCommentId,
            Content = comment.Content,
            IsPinned = comment.IsPinned,
            IsEdited = comment.IsEdited,
            CreatedOn = comment.CreatedOn,
            Replies = []
        };
    }

    public async Task<AnnouncementCommentResponse> UpdateCommentAsync(Guid courseId, Guid announcementId, Guid commentId,
        Guid userId, UpdateCommentRequest request, CancellationToken cancellationToken = default)
    {
        var course = await CourseHelper.GetCourseOrThrowAsync(_unitOfWork, courseId, cancellationToken);
        var enrollment = await CourseHelper.GetEnrollmentIfNotCreatorAsync(_enrollmentRepository, course, userId, cancellationToken);
        CourseHelper.EnsureEnrolledAccess(course, userId, enrollment);

        var announcement = await GetAnnouncementOrThrowAsync(announcementId, courseId, cancellationToken);

        var comment = await _unitOfWork.Repository<AnnouncementComment, Guid>()
            .GetByIdForUpdateAsync(commentId, cancellationToken);

        if (comment is null || comment.AnnouncementId != announcementId || comment.IsDeleted)
            throw NotFoundException.ForEntity<AnnouncementComment>(commentId);

        if (comment.UserId != userId)
            throw new ForbiddenException("You can only edit your own comments.");

        comment.UpdateContent(request.Content);
        await _unitOfWork.SaveChangesAsync(cancellationToken);

        var userName = await GetUserNameAsync(userId, cancellationToken);
        await _auditLogger.RecordAuditLogAsync(userId, userName, AuditAction.Update, AuditEntityType.Announcement,
            comment.Id.ToString(), $"Updated comment on announcement '{announcement.Title}' in course '{course.CourseName}'", cancellationToken: cancellationToken);

        var commenterName = await GetSingleUserNameAsync(userId, course.CreatorId, cancellationToken);

        return new AnnouncementCommentResponse
        {
            Id = comment.Id,
            AnnouncementId = comment.AnnouncementId,
            UserId = comment.UserId,
            CreatedByName = commenterName,
            ParentCommentId = comment.ParentCommentId,
            Content = comment.Content,
            IsPinned = comment.IsPinned,
            IsEdited = comment.IsEdited,
            CreatedOn = comment.CreatedOn,
            Replies = []
        };
    }

    public async Task DeleteCommentAsync(Guid courseId, Guid announcementId, Guid commentId, Guid userId, CancellationToken cancellationToken = default)
    {
        var course = await CourseHelper.GetCourseOrThrowAsync(_unitOfWork, courseId, cancellationToken);
        var enrollment = await CourseHelper.GetEnrollmentIfNotCreatorAsync(_enrollmentRepository, course, userId, cancellationToken);
        CourseHelper.EnsureEnrolledAccess(course, userId, enrollment);

        var announcement = await GetAnnouncementOrThrowAsync(announcementId, courseId, cancellationToken);

        var comment = await _unitOfWork.Repository<AnnouncementComment, Guid>()
            .GetByIdForUpdateAsync(commentId, cancellationToken);

        if (comment is null || comment.AnnouncementId != announcementId || comment.IsDeleted)
            throw NotFoundException.ForEntity<AnnouncementComment>(commentId);

        bool isInstructorOrCreator = course.CreatorId == userId || 
            (enrollment is not null && enrollment.Role == CourseRole.Instructor && enrollment.EnrollmentStatus == EnrollmentStatus.Accepted);

        if (comment.UserId != userId && !isInstructorOrCreator)
            throw new ForbiddenException("You do not have permission to delete this comment.");

        var spec = new TrackedCommentsSpecification(announcementId);
        var allComments = await _unitOfWork.Repository<AnnouncementComment, Guid>()
            .GetAsync(spec, cancellationToken);

        var repliesByParent = allComments
            .Where(c => c.ParentCommentId.HasValue)
            .GroupBy(c => c.ParentCommentId!.Value)
            .ToDictionary(g => g.Key, g => g.ToList());

        SoftDeleteCommentAndReplies(comment, repliesByParent, userId.ToString());

        await _unitOfWork.SaveChangesAsync(cancellationToken);

        var userName = await GetUserNameAsync(userId, cancellationToken);
        await _auditLogger.RecordAuditLogAsync(userId, userName, AuditAction.Delete, AuditEntityType.Announcement,
            comment.Id.ToString(), $"Deleted comment on announcement '{announcement.Title}' in course '{course.CourseName}'", cancellationToken: cancellationToken);
    }

    public async Task<List<AnnouncementCommentResponse>> GetCommentsAsync(Guid courseId, Guid announcementId, Guid userId, CancellationToken cancellationToken = default)
    {
        var course = await CourseHelper.GetCourseOrThrowAsync(_unitOfWork, courseId, cancellationToken);
        var enrollment = await CourseHelper.GetEnrollmentIfNotCreatorAsync(_enrollmentRepository, course, userId, cancellationToken);
        CourseHelper.EnsureEnrolledAccess(course, userId, enrollment);

        await GetAnnouncementOrThrowAsync(announcementId, courseId, cancellationToken);

        var comments = await _unitOfWork.Repository<AnnouncementComment, Guid>()
            .GetAsync(
                c => c.AnnouncementId == announcementId,
                cancellationToken);

        var userNameMap = await GetUserNameMapAsync(courseId, course.CreatorId, cancellationToken);
        var activeComments = comments.Where(c => !c.IsDeleted).ToList();
        var repliesByParent = activeComments
            .Where(c => c.ParentCommentId.HasValue)
            .GroupBy(c => c.ParentCommentId!.Value)
            .ToDictionary(g => g.Key, g => g.ToList());

        var topLevelComments = activeComments
            .Where(c => c.ParentCommentId == null)
            .OrderByDescending(c => c.IsPinned)
            .ThenByDescending(c => c.CreatedOn)
            .ToList();

        return topLevelComments.Select(c => MapComment(c, userNameMap, repliesByParent)).ToList();
    }

    public async Task PinCommentAsync(Guid courseId, Guid announcementId, Guid commentId, Guid userId, CancellationToken cancellationToken = default)
    {
        await SetCommentPinnedStateAsync(courseId, announcementId, commentId, userId, true, cancellationToken);
    }

    public async Task UnpinCommentAsync(Guid courseId, Guid announcementId, Guid commentId, Guid userId, CancellationToken cancellationToken = default)
    {
        await SetCommentPinnedStateAsync(courseId, announcementId, commentId, userId, false, cancellationToken);
    }

    #endregion

    #region Private Helpers

    private async Task<AnnouncementEntity> GetAnnouncementOrThrowAsync(Guid announcementId, Guid courseId, CancellationToken cancellationToken)
    {
        var announcement = await _unitOfWork.Repository<AnnouncementEntity, Guid>().GetByIdAsync(announcementId, cancellationToken);

        if (announcement is null || announcement.CourseId != courseId)
            throw NotFoundException.ForEntity<AnnouncementEntity>(announcementId);

        if (announcement.IsDeleted)
            throw new BusinessRuleException("AnnouncementDeleted", "This announcement has been deleted.");

        return announcement;
    }

    private async Task<AnnouncementEntity> GetAnnouncementForUpdateOrThrowAsync(Guid announcementId, Guid courseId, CancellationToken cancellationToken)
    {
        var announcement = await _unitOfWork.Repository<AnnouncementEntity, Guid>().GetByIdForUpdateAsync(announcementId, cancellationToken);

        if (announcement is null || announcement.CourseId != courseId)
            throw NotFoundException.ForEntity<AnnouncementEntity>(announcementId);

        if (announcement.IsDeleted)
            throw new BusinessRuleException("AnnouncementDeleted", "This announcement has been deleted.");

        return announcement;
    }

    private async Task<AnnouncementDetailResponse> GetAnnouncementDetailAsync(Guid announcementId, Guid courseId, CancellationToken cancellationToken)
    {
        var announcement = await _unitOfWork.Repository<AnnouncementEntity, Guid>()
            .GetByIdAsync(announcementId, false, cancellationToken, a => a.Attachments, a => a.Comments);

        if (announcement is null || announcement.CourseId != courseId)
            throw NotFoundException.ForEntity<AnnouncementEntity>(announcementId);

        if (announcement.IsDeleted)
            throw new BusinessRuleException("AnnouncementDeleted", "This announcement has been deleted.");

        var course = await _unitOfWork.Repository<Course, Guid>().GetByIdAsync(courseId, cancellationToken);
        var creatorId = course?.CreatorId ?? Guid.Empty;

        var userNameMap = await GetUserNameMapAsync(courseId, creatorId, cancellationToken);
        var creatorName = userNameMap.TryGetValue(announcement.CreatedByUserId, out var name) ? name : "Unknown User";

        return AnnouncementDetailResponse.FromEntity(announcement, creatorName);
    }

    private async Task UploadAndCreateAttachmentsAsync(
        Guid announcementId, Guid courseId,
        List<(Stream Stream, string FileName, string? ContentType)> files,
        CancellationToken cancellationToken)
    {
        foreach (var file in files)
        {
            var storageResult = await _fileStorageService.SaveFileAsync(
                file.Stream,
                file.FileName,
                $"courses/{courseId}/announcements/{announcementId}/attachments",
                new FileStorageOptions { ContentType = file.ContentType, GenerateUniqueName = true },
                cancellationToken);

            if (!storageResult.Success)
            {
                _logger.LogError("Failed to upload attachment {FileName} for announcement {AnnouncementId}: {Error}",
                    file.FileName, announcementId, storageResult.ErrorMessage);
                throw new BusinessRuleException("FileUploadFailed", $"Failed to upload file '{file.FileName}'. Please try again.");
            }

            var attachment = AnnouncementAttachment.Create(
                announcementId,
                file.FileName,
                Path.GetExtension(file.FileName),
                storageResult.Size,
                storageResult.FilePath ?? storageResult.Url ?? string.Empty);

            await _unitOfWork.Repository<AnnouncementAttachment, Guid>().AddAsync(attachment, cancellationToken);
        }
    }

    private async Task RemoveAttachmentsAsync(Guid announcementId, List<Guid> attachmentIds, Guid userId, CancellationToken cancellationToken)
    {
        foreach (var attachmentId in attachmentIds)
        {
            var attachment = await _unitOfWork.Repository<AnnouncementAttachment, Guid>()
                .GetByIdForUpdateAsync(attachmentId, cancellationToken);

            if (attachment is null || attachment.AnnouncementId != announcementId)
                throw NotFoundException.ForEntity<AnnouncementAttachment>(attachmentId);

            if (attachment.IsDeleted)
                continue;

            attachment.MarkAsDeleted(userId.ToString());
        }
    }

    private async Task SetCommentPinnedStateAsync(Guid courseId, Guid announcementId, Guid commentId, Guid userId, bool isPinned, CancellationToken cancellationToken)
    {
        var course = await CourseHelper.GetCourseOrThrowAsync(_unitOfWork, courseId, cancellationToken);
        var enrollment = await CourseHelper.GetEnrollmentIfNotCreatorAsync(_enrollmentRepository, course, userId, cancellationToken);
        CourseHelper.EnsureCreatorOrInstructorAccess(course, userId, enrollment);

        await GetAnnouncementOrThrowAsync(announcementId, courseId, cancellationToken);

        var comment = await _unitOfWork.Repository<AnnouncementComment, Guid>()
            .GetByIdForUpdateAsync(commentId, cancellationToken);

        if (comment is null || comment.AnnouncementId != announcementId || comment.IsDeleted)
            throw NotFoundException.ForEntity<AnnouncementComment>(commentId);

        if (isPinned)
            comment.Pin();
        else
            comment.Unpin();

        await _unitOfWork.SaveChangesAsync(cancellationToken);

        var userName = await GetUserNameAsync(userId, cancellationToken);
        var pinStatus = isPinned ? "Pinned" : "Unpinned";
        await _auditLogger.RecordAuditLogAsync(userId, userName, AuditAction.Update, AuditEntityType.Announcement,
            comment.Id.ToString(), $"{pinStatus} comment on announcement '{comment.AnnouncementId}' in course '{course.CourseName}'", cancellationToken: cancellationToken);
    }

    private async Task<Dictionary<Guid, string>> GetUserNameMapAsync(Guid courseId, Guid creatorId, CancellationToken cancellationToken)
    {
        var enrollments = await _enrollmentRepository.GetAcceptedEnrollmentsAsync(courseId, cancellationToken);
        var userNameMap = enrollments.ToDictionary(e => e.UserId, e => $"{e.FirstName} {e.LastName}");

        if (creatorId != Guid.Empty && !userNameMap.ContainsKey(creatorId))
        {
            try
            {
                var creatorProfile = await _identityService.GetUserProfileAsync(creatorId, cancellationToken);
                userNameMap[creatorId] = $"{creatorProfile.FirstName} {creatorProfile.LastName}";
            }
            catch
            {
                userNameMap[creatorId] = "Course Creator";
            }
        }

        return userNameMap;
    }

    private async Task<string> GetSingleUserNameAsync(Guid userId, Guid creatorId, CancellationToken cancellationToken)
    {
        if (userId == creatorId)
        {
            try
            {
                var creatorProfile = await _identityService.GetUserProfileAsync(creatorId, cancellationToken);
                return $"{creatorProfile.FirstName} {creatorProfile.LastName}";
            }
            catch
            {
                return "Course Creator";
            }
        }

        try
        {
            var userProfile = await _identityService.GetUserProfileAsync(userId, cancellationToken);
            return $"{userProfile.FirstName} {userProfile.LastName}";
        }
        catch
        {
            return "Unknown User";
        }
    }

    private static void EnsureAnnouncementOwnerOrCourseCreator(Course course, AnnouncementEntity announcement, Guid userId, CourseEnrollment? enrollment, string action)
    {
        if (course.CreatorId == userId || announcement.CreatedByUserId == userId)
            return;

        if (enrollment is not null && enrollment.Role == CourseRole.Instructor && enrollment.EnrollmentStatus == EnrollmentStatus.Accepted)
            return;

        throw new ForbiddenException($"You do not have permission to {action} this announcement.");
    }

    private static void SoftDeleteCommentAndReplies(
        AnnouncementComment comment,
        Dictionary<Guid, List<AnnouncementComment>> repliesByParent,
        string deletedBy)
    {
        comment.MarkAsDeleted(deletedBy);

        if (repliesByParent.TryGetValue(comment.Id, out var replies))
        {
            foreach (var reply in replies)
            {
                SoftDeleteCommentAndReplies(reply, repliesByParent, deletedBy);
            }
        }
    }

    private AnnouncementCommentResponse MapComment(
        AnnouncementComment comment,
        Dictionary<Guid, string> userNameMap,
        IReadOnlyDictionary<Guid, List<AnnouncementComment>> repliesByParent)
    {
        var userName = userNameMap.TryGetValue(comment.UserId, out var name) ? name : "Unknown User";

        return new AnnouncementCommentResponse
        {
            Id = comment.Id,
            AnnouncementId = comment.AnnouncementId,
            UserId = comment.UserId,
            CreatedByName = userName,
            ParentCommentId = comment.ParentCommentId,
            Content = comment.Content,
            IsPinned = comment.IsPinned,
            IsEdited = comment.IsEdited,
            CreatedOn = comment.CreatedOn,
            Replies = repliesByParent.TryGetValue(comment.Id, out var replies)
                ? replies
                .OrderBy(r => r.CreatedOn)
                .Select(r => MapComment(r, userNameMap, repliesByParent))
                .ToList()
                : []
        };
    }

    private async Task NotifyAnnouncementCommentRecipientsAsync(
        Guid courseId,
        string courseName,
        AnnouncementEntity announcement,
        Guid actorUserId,
        Guid? parentCommentAuthorId,
        CancellationToken cancellationToken)
    {
        var notifiedUserIds = new HashSet<Guid> { actorUserId };

        if (parentCommentAuthorId.HasValue && notifiedUserIds.Add(parentCommentAuthorId.Value))
        {
            try
            {
                var (replyTitle, replyMessage) = NotificationMessages.NewAnnouncementReply(announcement.Title, courseName);
                await _notificationService.CreateNotificationForUserAsync(
                    parentCommentAuthorId.Value,
                    courseId,
                    NotificationType.NewAnnouncementComment,
                    replyTitle,
                    replyMessage,
                    announcement.Id,
                    cancellationToken);
            }
            catch (Exception ex)
            {
                _logger.LogError(ex, "Failed to notify parent comment author for announcement {AnnouncementId}.", announcement.Id);
            }
        }

        if (notifiedUserIds.Add(announcement.CreatedByUserId))
        {
            try
            {
                var (commentTitle, commentMessage) = NotificationMessages.NewAnnouncementComment(announcement.Title, courseName);
                await _notificationService.CreateNotificationForUserAsync(
                    announcement.CreatedByUserId,
                    courseId,
                    NotificationType.NewAnnouncementComment,
                    commentTitle,
                    commentMessage,
                    announcement.Id,
                    cancellationToken);
            }
            catch (Exception ex)
            {
                _logger.LogError(ex, "Failed to notify announcement author for announcement {AnnouncementId}.", announcement.Id);
            }
        }
    }

    #endregion
}

public class TrackedCommentsSpecification : BaseSpecification<AnnouncementComment>
{
    public TrackedCommentsSpecification(Guid announcementId)
        : base(c => c.AnnouncementId == announcementId)
    {
        ApplyNoTracking(false);
    }
}
