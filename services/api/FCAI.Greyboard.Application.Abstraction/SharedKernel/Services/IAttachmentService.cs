
namespace FCAI.Greyboard.Application.Abstraction.SharedKernel.Services
{
    /// <summary>
    /// Attachment service for managing file attachments related to entities
    /// </summary>
    public interface IAttachmentService
    {
        /// <summary>
        /// Gets attachments by parent entity
        /// </summary>
        Task<IEnumerable<AttachmentDto>> GetAttachmentsByParentAsync(string parentType, string parentId,
            CancellationToken cancellationToken = default);

        /// <summary>
        /// Gets attachments in a folder
        /// </summary>
        Task<IEnumerable<AttachmentDto>> GetDocumentsByFolderAsync(string folderPath,
            CancellationToken cancellationToken = default);

        /// <summary>
        /// Gets a single attachment
        /// </summary>
        Task<AttachmentDto?> GetAttachmentAsync(string attachmentId, CancellationToken cancellationToken = default);

        /// <summary>
        /// Gets attachment file name
        /// </summary>
        Task<string?> GetAttachmentFileNameAsync(string attachmentId, CancellationToken cancellationToken = default);

        /// <summary>
        /// Gets file content
        /// </summary>
        Task<FileDownloadResult?> GetFileAsync(string attachmentId, CancellationToken cancellationToken = default);

        /// <summary>
        /// Uploads attachments and optionally deletes existing ones
        /// </summary>
        Task<AttachmentUploadResult> UploadAttachmentsAsync(AttachmentUploadRequest request,
            CancellationToken cancellationToken = default);

        /// <summary>
        /// Uploads and replaces existing attachments
        /// </summary>
        Task<AttachmentUploadResult> UploadAndReplaceAttachmentsAsync(AttachmentUploadRequest request,
            IEnumerable<string>? attachmentIdsToDelete = null, CancellationToken cancellationToken = default);

        /// <summary>
        /// Deletes an attachment
        /// </summary>
        Task<bool> DeleteAttachmentAsync(string attachmentId, CancellationToken cancellationToken = default);

        /// <summary>
        /// Deletes multiple attachments
        /// </summary>
        Task<int> DeleteAttachmentsAsync(IEnumerable<string> attachmentIds,
            CancellationToken cancellationToken = default);

        /// <summary>
        /// Renames a folder and updates all file paths
        /// </summary>
        Task<bool> RenameFolderAsync(string oldPath, string newPath, CancellationToken cancellationToken = default);

        /// <summary>
        /// Moves attachments to a different folder
        /// </summary>
        Task<bool> MoveAttachmentsAsync(IEnumerable<string> attachmentIds, string targetFolder,
            CancellationToken cancellationToken = default);

        /// <summary>
        /// Validates file type against allowed types
        /// </summary>
        bool ValidateFileType(string fileName, IEnumerable<string> allowedExtensions);

        /// <summary>
        /// Validates file type against allowed MIME types
        /// </summary>
        bool ValidateFileMimeType(string contentType, IEnumerable<string> allowedMimeTypes);

        /// <summary>
        /// Validates file size
        /// </summary>
        bool ValidateFileSize(long fileSize, long maxSizeInBytes);

        /// <summary>
        /// Gets allowed file types for a category
        /// </summary>
        IEnumerable<string> GetAllowedFileTypes(AttachmentCategory category);

        /// <summary>
        /// Gets maximum file size for a category
        /// </summary>
        long GetMaxFileSize(AttachmentCategory category);
    }

    /// <summary>
    /// Attachment DTO
    /// </summary>
    public class AttachmentDto
    {
        public string Id { get; set; } = string.Empty;
        public string FileName { get; set; } = string.Empty;
        public string OriginalFileName { get; set; } = string.Empty;
        public string FilePath { get; set; } = string.Empty;
        public string? Url { get; set; }
        public string ContentType { get; set; } = string.Empty;
        public long Size { get; set; }
        public string? ParentType { get; set; }
        public string? ParentId { get; set; }
        public AttachmentCategory Category { get; set; }
        public DateTime UploadedAt { get; set; }
        public string? UploadedBy { get; set; }
        public Dictionary<string, string>? Metadata { get; set; }
    }

    /// <summary>
    /// Attachment upload request
    /// </summary>
    public class AttachmentUploadRequest
    {
        public IEnumerable<FileUploadRequest> Files { get; set; } = [];
        public string ParentType { get; set; } = string.Empty;
        public string ParentId { get; set; } = string.Empty;
        public AttachmentCategory Category { get; set; } = AttachmentCategory.General;
        public string? SubFolder { get; set; }
        public string UploadedBy { get; set; } = string.Empty;
        public Dictionary<string, string>? Metadata { get; set; }
    }

    /// <summary>
    /// Attachment upload result
    /// </summary>
    public class AttachmentUploadResult
    {
        public bool Success { get; set; }
        public IEnumerable<AttachmentDto> UploadedAttachments { get; set; } = [];
        public IEnumerable<AttachmentUploadError> Errors { get; set; } = [];
        public int SuccessCount => UploadedAttachments.Count();
        public int ErrorCount => Errors.Count();
    }

    /// <summary>
    /// Attachment upload error
    /// </summary>
    public class AttachmentUploadError
    {
        public string FileName { get; set; } = string.Empty;
        public string ErrorMessage { get; set; } = string.Empty;
        public string? ErrorCode { get; set; }
    }

    /// <summary>
    /// Attachment categories
    /// </summary>
    public enum AttachmentCategory
    {
        General,
        CourseMaterial,
        Assignment,
        AssignmentSubmission,
        ProfilePicture,
        ExamAttachment,
        ForumAttachment,
        Message,
        Announcement
    }
}
