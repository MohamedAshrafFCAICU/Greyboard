// Infrastructure/SharedKernel/Attachments/AttachmentService.cs
using Greyboard.Application.Abstractions.SharedKernel.Constants;
using Microsoft.Extensions.Logging;
using FCAI.Greyboard.Application.Abstraction.SharedKernel.Services;

namespace Greyboard.Infrastructure.SharedKernel.Attachments;

/// <summary>
/// Attachment service implementation
/// </summary>
public class AttachmentService : IAttachmentService
{
    private readonly IFileStorageService _fileStorageService;
    private readonly ILogger<AttachmentService> _logger;

    // In-memory store for demo - in production, use a database repository
    private static readonly Dictionary<string, AttachmentDto> _attachments = new();

    private static readonly Dictionary<AttachmentCategory, (string[] Extensions, long MaxSize)> _categorySettings = new()
    {
        [AttachmentCategory.General] = (SystemConstants.AllowedFileExtensions.Documents
            .Concat(SystemConstants.AllowedFileExtensions.Images).ToArray(), SystemConstants.FileStorage.MaxFileSizeBytes),
        [AttachmentCategory.CourseMaterial] = (SystemConstants.AllowedFileExtensions.Documents
            .Concat(SystemConstants.AllowedFileExtensions.Videos)
            .Concat(SystemConstants.AllowedFileExtensions.Images).ToArray(), SystemConstants.FileStorage.MaxVideoSizeBytes),
        [AttachmentCategory.Assignment] = (SystemConstants.AllowedFileExtensions.Documents
            .Concat(SystemConstants.AllowedFileExtensions.Images).ToArray(), SystemConstants.FileStorage.MaxFileSizeBytes),
        [AttachmentCategory.AssignmentSubmission] = (SystemConstants.AllowedFileExtensions.Documents
            .Concat(SystemConstants.AllowedFileExtensions.Images)
            .Concat(SystemConstants.AllowedFileExtensions.Archives)
            .Concat(SystemConstants.AllowedFileExtensions.Code).ToArray(), SystemConstants.FileStorage.MaxFileSizeBytes),
        [AttachmentCategory.ProfilePicture] = (SystemConstants.AllowedFileExtensions.Images, SystemConstants.FileStorage.MaxProfilePictureSizeBytes),
        [AttachmentCategory.ExamAttachment] = (SystemConstants.AllowedFileExtensions.Documents
            .Concat(SystemConstants.AllowedFileExtensions.Images).ToArray(), SystemConstants.FileStorage.MaxFileSizeBytes),
        [AttachmentCategory.ForumAttachment] = (SystemConstants.AllowedFileExtensions.Documents
            .Concat(SystemConstants.AllowedFileExtensions.Images).ToArray(), 10 * 1024 * 1024), // 10MB
        [AttachmentCategory.Message] = (SystemConstants.AllowedFileExtensions.Documents
            .Concat(SystemConstants.AllowedFileExtensions.Images).ToArray(), 10 * 1024 * 1024), // 10MB
        [AttachmentCategory.Announcement] = (SystemConstants.AllowedFileExtensions.Documents
            .Concat(SystemConstants.AllowedFileExtensions.Images).ToArray(), SystemConstants.FileStorage.MaxFileSizeBytes),
    };

    public AttachmentService(
        IFileStorageService fileStorageService,
        ILogger<AttachmentService> logger)
    {
        _fileStorageService = fileStorageService;
        _logger = logger;
    }

    public Task<IEnumerable<AttachmentDto>> GetAttachmentsByParentAsync(string parentType, string parentId,
        CancellationToken cancellationToken = default)
    {
        var attachments = _attachments.Values
            .Where(a => a.ParentType == parentType && a.ParentId == parentId)
            .ToList();

        return Task.FromResult<IEnumerable<AttachmentDto>>(attachments);
    }

    public async Task<IEnumerable<AttachmentDto>> GetDocumentsByFolderAsync(string folderPath,
        CancellationToken cancellationToken = default)
    {
        var files = await _fileStorageService.ListFilesAsync(folderPath, cancellationToken: cancellationToken);

        return files.Select(f => new AttachmentDto
        {
            Id = Guid.NewGuid().ToString(),
            FileName = f.Name,
            OriginalFileName = f.Name,
            FilePath = f.Path,
            ContentType = f.ContentType ?? "application/octet-stream",
            Size = f.Size,
            UploadedAt = f.CreatedAt
        });
    }

    public Task<AttachmentDto?> GetAttachmentAsync(string attachmentId, CancellationToken cancellationToken = default)
    {
        _attachments.TryGetValue(attachmentId, out var attachment);
        return Task.FromResult(attachment);
    }

    public Task<string?> GetAttachmentFileNameAsync(string attachmentId, CancellationToken cancellationToken = default)
    {
        _attachments.TryGetValue(attachmentId, out var attachment);
        return Task.FromResult(attachment?.OriginalFileName);
    }

    public async Task<FileDownloadResult?> GetFileAsync(string attachmentId, CancellationToken cancellationToken = default)
    {
        if (!_attachments.TryGetValue(attachmentId, out var attachment))
        {
            return null;
        }

        return await _fileStorageService.DownloadFileAsync(attachment.FilePath, cancellationToken);
    }

    public async Task<AttachmentUploadResult> UploadAttachmentsAsync(AttachmentUploadRequest request,
        CancellationToken cancellationToken = default)
    {
        var uploadedAttachments = new List<AttachmentDto>();
        var errors = new List<AttachmentUploadError>();

        // FIX: Use TryGetValue with tuple deconstruction
        var (allowedExtensions, maxSize) = GetCategorySettings(request.Category);

        foreach (var file in request.Files)
        {
            // Validate file
            if (!ValidateFileType(file.FileName, allowedExtensions))
            {
                errors.Add(new AttachmentUploadError
                {
                    FileName = file.FileName,
                    ErrorMessage = $"File type not allowed for {request.Category}",
                    ErrorCode = "INVALID_FILE_TYPE"
                });
                continue;
            }

            if (!ValidateFileSize(file.Length, maxSize))
            {
                errors.Add(new AttachmentUploadError
                {
                    FileName = file.FileName,
                    ErrorMessage = $"File size exceeds maximum of {maxSize / (1024 * 1024)}MB",
                    ErrorCode = "FILE_TOO_LARGE"
                });
                continue;
            }

            try
            {
                var container = GetContainerForCategory(request.Category);
                var result = await _fileStorageService.SaveFileAsync(
                    file.Content,
                    file.FileName,
                    container,
                    new FileStorageOptions
                    {
                        ContentType = file.ContentType,
                        SubFolder = request.SubFolder ?? $"{request.ParentType}/{request.ParentId}",
                        GenerateUniqueName = true,
                        Metadata = request.Metadata
                    },
                    cancellationToken);

                if (result.Success)
                {
                    var attachment = new AttachmentDto
                    {
                        Id = Guid.NewGuid().ToString(),
                        FileName = result.FileName!,
                        OriginalFileName = file.FileName,
                        FilePath = result.FilePath!,
                        Url = result.Url,
                        ContentType = file.ContentType,
                        Size = result.Size,
                        ParentType = request.ParentType,
                        ParentId = request.ParentId,
                        Category = request.Category,
                        UploadedAt = DateTime.UtcNow,
                        UploadedBy = request.UploadedBy,
                        Metadata = request.Metadata
                    };

                    _attachments[attachment.Id] = attachment;
                    uploadedAttachments.Add(attachment);
                }
                else
                {
                    errors.Add(new AttachmentUploadError
                    {
                        FileName = file.FileName,
                        ErrorMessage = result.ErrorMessage ?? "Upload failed",
                        ErrorCode = "UPLOAD_FAILED"
                    });
                }
            }
            catch (Exception ex)
            {
                _logger.LogError(ex, "Failed to upload attachment {FileName}", file.FileName);
                errors.Add(new AttachmentUploadError
                {
                    FileName = file.FileName,
                    ErrorMessage = ex.Message,
                    ErrorCode = "UPLOAD_EXCEPTION"
                });
            }
        }

        return new AttachmentUploadResult
        {
            Success = uploadedAttachments.Any() && !errors.Any(),
            UploadedAttachments = uploadedAttachments,
            Errors = errors
        };
    }

    public async Task<AttachmentUploadResult> UploadAndReplaceAttachmentsAsync(AttachmentUploadRequest request,
        IEnumerable<string>? attachmentIdsToDelete = null, CancellationToken cancellationToken = default)
    {
        // Delete specified attachments
        if (attachmentIdsToDelete?.Any() == true)
        {
            await DeleteAttachmentsAsync(attachmentIdsToDelete, cancellationToken);
        }

        // Upload new attachments
        return await UploadAttachmentsAsync(request, cancellationToken);
    }

    public async Task<bool> DeleteAttachmentAsync(string attachmentId, CancellationToken cancellationToken = default)
    {
        if (!_attachments.TryGetValue(attachmentId, out var attachment))
        {
            return false;
        }

        var deleted = await _fileStorageService.DeleteFileAsync(attachment.FilePath, cancellationToken);

        if (deleted)
        {
            _attachments.Remove(attachmentId);
        }

        return deleted;
    }

    public async Task<int> DeleteAttachmentsAsync(IEnumerable<string> attachmentIds, CancellationToken cancellationToken = default)
    {
        var deletedCount = 0;

        foreach (var id in attachmentIds)
        {
            if (await DeleteAttachmentAsync(id, cancellationToken))
            {
                deletedCount++;
            }
        }

        return deletedCount;
    }

    public async Task<bool> RenameFolderAsync(string oldPath, string newPath, CancellationToken cancellationToken = default)
    {
        try
        {
            var files = await _fileStorageService.ListFilesAsync(oldPath, cancellationToken: cancellationToken);

            foreach (var file in files)
            {
                var newFilePath = file.Path.Replace(oldPath, newPath);
                await _fileStorageService.MoveFileAsync(file.Path, newFilePath, cancellationToken);

                // Update attachment records
                var attachment = _attachments.Values.FirstOrDefault(a => a.FilePath == file.Path);
                if (attachment != null)
                {
                    attachment.FilePath = newFilePath;
                }
            }

            _logger.LogInformation("Renamed folder from {OldPath} to {NewPath}", oldPath, newPath);
            return true;
        }
        catch (Exception ex)
        {
            _logger.LogError(ex, "Failed to rename folder from {OldPath} to {NewPath}", oldPath, newPath);
            return false;
        }
    }

    public async Task<bool> MoveAttachmentsAsync(IEnumerable<string> attachmentIds, string targetFolder,
        CancellationToken cancellationToken = default)
    {
        try
        {
            foreach (var id in attachmentIds)
            {
                if (_attachments.TryGetValue(id, out var attachment))
                {
                    var newPath = Path.Combine(targetFolder, attachment.FileName);
                    var result = await _fileStorageService.MoveFileAsync(attachment.FilePath, newPath, cancellationToken);

                    if (result?.Success == true)
                    {
                        attachment.FilePath = result.FilePath!;
                        attachment.Url = result.Url;
                    }
                }
            }

            return true;
        }
        catch (Exception ex)
        {
            _logger.LogError(ex, "Failed to move attachments to {TargetFolder}", targetFolder);
            return false;
        }
    }

    public bool ValidateFileType(string fileName, IEnumerable<string> allowedExtensions)
    {
        var extension = Path.GetExtension(fileName).ToLowerInvariant();
        return allowedExtensions.Contains(extension, StringComparer.OrdinalIgnoreCase);
    }

    public bool ValidateFileMimeType(string contentType, IEnumerable<string> allowedMimeTypes)
    {
        return allowedMimeTypes.Contains(contentType, StringComparer.OrdinalIgnoreCase);
    }

    public bool ValidateFileSize(long fileSize, long maxSizeInBytes)
    {
        return fileSize <= maxSizeInBytes;
    }

    public IEnumerable<string> GetAllowedFileTypes(AttachmentCategory category)
    {
        var (extensions, _) = GetCategorySettings(category);
        return extensions;
    }

    public long GetMaxFileSize(AttachmentCategory category)
    {
        var (_, maxSize) = GetCategorySettings(category);
        return maxSize;
    }

    /// <summary>
    /// Gets category settings with fallback to defaults
    /// </summary>
    private static (string[] Extensions, long MaxSize) GetCategorySettings(AttachmentCategory category)
    {
        if (_categorySettings.TryGetValue(category, out var settings))
        {
            return settings;
        }

        // Return default settings
        return (SystemConstants.AllowedFileExtensions.Documents, SystemConstants.FileStorage.MaxFileSizeBytes);
    }

    private static string GetContainerForCategory(AttachmentCategory category)
    {
        return category switch
        {
            AttachmentCategory.CourseMaterial => SystemConstants.FileStorage.CourseMaterialsContainer,
            AttachmentCategory.Assignment => SystemConstants.FileStorage.AssignmentsContainer,
            AttachmentCategory.AssignmentSubmission => SystemConstants.FileStorage.SubmissionsContainer,
            AttachmentCategory.ProfilePicture => SystemConstants.FileStorage.ProfilePicturesContainer,
            _ => SystemConstants.FileStorage.AttachmentsContainer
        };
    }
}