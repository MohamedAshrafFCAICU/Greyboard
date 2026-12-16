
namespace FCAI.Greyboard.Application.Abstraction.SharedKernel.Services
{
    /// <summary>
    /// File storage service abstraction
    /// </summary>
    public interface IFileStorageService
    {
        /// <summary>
        /// Saves a file to storage
        /// </summary>
        Task<FileStorageResult> SaveFileAsync(Stream stream, string fileName, string containerName,
            FileStorageOptions? options = null, CancellationToken cancellationToken = default);

        /// <summary>
        /// Saves a file from byte array
        /// </summary>
        Task<FileStorageResult> SaveFileAsync(byte[] content, string fileName, string containerName,
            FileStorageOptions? options = null, CancellationToken cancellationToken = default);

        /// <summary>
        /// Uploads files to temporary storage
        /// </summary>
        Task<IEnumerable<FileStorageResult>> UploadTemporaryFilesAsync(IEnumerable<FileUploadRequest> files,
            string sessionId, CancellationToken cancellationToken = default);

        /// <summary>
        /// Gets file as stream
        /// </summary>
        Task<Stream?> GetFileStreamAsync(string filePath, CancellationToken cancellationToken = default);

        /// <summary>
        /// Gets file as byte array
        /// </summary>
        Task<byte[]?> GetFileAsync(string filePath, CancellationToken cancellationToken = default);

        /// <summary>
        /// Gets file information
        /// </summary>
        Task<FileInfo?> GetFileInfoAsync(string filePath, CancellationToken cancellationToken = default);

        /// <summary>
        /// Downloads file with content disposition
        /// </summary>
        Task<FileDownloadResult?> DownloadFileAsync(string filePath, CancellationToken cancellationToken = default);

        /// <summary>
        /// Opens a seekable read stream for range-enabled streaming downloads without buffering the whole file in memory
        /// </summary>
        Task<FileStreamDownloadResult?> OpenReadStreamAsync(string filePath, CancellationToken cancellationToken = default);

        /// <summary>
        /// Deletes a file
        /// </summary>
        Task<bool> DeleteFileAsync(string filePath, CancellationToken cancellationToken = default);

        /// <summary>
        /// Deletes multiple files
        /// </summary>
        Task<int> DeleteFilesAsync(IEnumerable<string> filePaths, CancellationToken cancellationToken = default);

        /// <summary>
        /// Moves file from temporary to permanent storage
        /// </summary>
        Task<FileStorageResult?> MoveFileAsync(string sourcePath, string destinationPath,
            CancellationToken cancellationToken = default);

        /// <summary>
        /// Moves temporary file to permanent location on success or deletes on failure
        /// </summary>
        Task<FileStorageResult?> MoveFileOnSuccessOrDeleteAsync(string tempPath, string permanentPath,
            bool success, CancellationToken cancellationToken = default);

        /// <summary>
        /// Copies a file
        /// </summary>
        Task<FileStorageResult?> CopyFileAsync(string sourcePath, string destinationPath,
            CancellationToken cancellationToken = default);

        /// <summary>
        /// Checks if file exists
        /// </summary>
        Task<bool> FileExistsAsync(string filePath, CancellationToken cancellationToken = default);

        /// <summary>
        /// Gets signed URL for direct access
        /// </summary>
        Task<string?> GetSignedUrlAsync(string filePath, TimeSpan expiry, CancellationToken cancellationToken = default);

        /// <summary>
        /// Gets list of files in a directory/container
        /// </summary>
        Task<IEnumerable<FileInfo>> ListFilesAsync(string containerName, string? prefix = null,
            CancellationToken cancellationToken = default);

        /// <summary>
        /// Converts stream to byte array
        /// </summary>
        Task<byte[]> ConvertStreamToBytesAsync(Stream stream, CancellationToken cancellationToken = default);
    }

    /// <summary>
    /// File upload request
    /// </summary>
    public class FileUploadRequest
    {
        public Stream Content { get; set; } = Stream.Null;
        public string FileName { get; set; } = string.Empty;
        public string ContentType { get; set; } = "application/octet-stream";
        public long Length { get; set; }
        public Dictionary<string, string>? Metadata { get; set; }
    }

    /// <summary>
    /// File storage options
    /// </summary>
    public class FileStorageOptions
    {
        public string? ContentType { get; set; }
        public Dictionary<string, string>? Metadata { get; set; }
        public bool OverwriteExisting { get; set; }
        public string? SubFolder { get; set; }
        public bool GenerateUniqueName { get; set; } = true;
        public FileAccessLevel AccessLevel { get; set; } = FileAccessLevel.Private;
    }

    /// <summary>
    /// File storage result
    /// </summary>
    public class FileStorageResult
    {
        public bool Success { get; set; }
        public string? FilePath { get; set; }
        public string? FileName { get; set; }
        public string? OriginalFileName { get; set; }
        public string? Url { get; set; }
        public long Size { get; set; }
        public string? ContentType { get; set; }
        public string? ErrorMessage { get; set; }
        public DateTime UploadedAt { get; set; } = DateTime.UtcNow;

        public static FileStorageResult SuccessResult(string filePath, string fileName, string? url, long size, string contentType)
            => new()
            {
                Success = true,
                FilePath = filePath,
                FileName = fileName,
                Url = url,
                Size = size,
                ContentType = contentType
            };

        public static FileStorageResult FailureResult(string error)
            => new() { Success = false, ErrorMessage = error };
    }

    /// <summary>
    /// File download result
    /// </summary>
    public class FileDownloadResult
    {
        public byte[] Content { get; set; } = [];
        public string FileName { get; set; } = string.Empty;
        public string ContentType { get; set; } = "application/octet-stream";
        public long Size { get; set; }
    }

    /// <summary>
    /// Stream-backed file download result for HTTP Range streaming without full-file buffering
    /// </summary>
    public class FileStreamDownloadResult
    {
        public Stream Content { get; set; } = Stream.Null;
        public string FileName { get; set; } = string.Empty;
        public string ContentType { get; set; } = "application/octet-stream";
        public long Size { get; set; }
    }

    /// <summary>
    /// File information
    /// </summary>
    public class FileInfo
    {
        public string Name { get; set; } = string.Empty;
        public string Path { get; set; } = string.Empty;
        public long Size { get; set; }
        public string? ContentType { get; set; }
        public DateTime CreatedAt { get; set; }
        public DateTime? ModifiedAt { get; set; }
        public Dictionary<string, string>? Metadata { get; set; }
    }

    public enum FileAccessLevel
    {
        Private,
        Public,
        Authenticated
    }
}
