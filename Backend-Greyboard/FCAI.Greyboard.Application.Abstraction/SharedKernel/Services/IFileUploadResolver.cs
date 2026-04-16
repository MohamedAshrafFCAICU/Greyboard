
namespace FCAI.Greyboard.Application.Abstraction.SharedKernel.Services
{
    /// <summary>
    /// File upload resolver for handling temporary uploads
    /// </summary>
    public interface IFileUploadResolver
    {
        /// <summary>
        /// Gets the current user name for file operations
        /// </summary>
        Task<string> GetUserNameAsync(CancellationToken cancellationToken = default);

        /// <summary>
        /// Gets the current user ID
        /// </summary>
        Task<string?> GetUserIdAsync(CancellationToken cancellationToken = default);

        /// <summary>
        /// Resolves temporary uploads to permanent storage
        /// </summary>
        Task<FileResolveResult> ResolveTemporaryUploadAsync(TemporaryUploadResolveRequest request,
            CancellationToken cancellationToken = default);

        /// <summary>
        /// Resolves multiple temporary uploads
        /// </summary>
        Task<IEnumerable<FileResolveResult>> ResolveTemporaryUploadsAsync(
            IEnumerable<TemporaryUploadResolveRequest> requests,
            CancellationToken cancellationToken = default);

        /// <summary>
        /// Cleans up temporary files for a session
        /// </summary>
        Task<int> CleanupTemporaryFilesAsync(string sessionId, CancellationToken cancellationToken = default);

        /// <summary>
        /// Cleans up expired temporary files
        /// </summary>
        Task<int> CleanupExpiredTemporaryFilesAsync(TimeSpan maxAge, CancellationToken cancellationToken = default);

        /// <summary>
        /// Validates temporary file exists and is accessible
        /// </summary>
        Task<bool> ValidateTemporaryFileAsync(string tempFilePath, CancellationToken cancellationToken = default);

        /// <summary>
        /// Gets temporary file info
        /// </summary>
        Task<TemporaryFileInfo?> GetTemporaryFileInfoAsync(string tempFilePath,
            CancellationToken cancellationToken = default);

        /// <summary>
        /// Generates a unique session ID for temporary uploads
        /// </summary>
        string GenerateSessionId();

        /// <summary>
        /// Gets the temporary storage path for a session
        /// </summary>
        string GetTemporaryPath(string sessionId);
    }

    /// <summary>
    /// Request to resolve temporary upload
    /// </summary>
    public class TemporaryUploadResolveRequest
    {
        public string TemporaryFilePath { get; set; } = string.Empty;
        public string DestinationContainer { get; set; } = string.Empty;
        public string? DestinationSubFolder { get; set; }
        public string? NewFileName { get; set; }
        public bool DeleteOnFailure { get; set; } = true;
        public Dictionary<string, string>? Metadata { get; set; }
    }

    /// <summary>
    /// Result of file resolution
    /// </summary>
    public class FileResolveResult
    {
        public bool Success { get; set; }
        public string? OriginalPath { get; set; }
        public string? ResolvedPath { get; set; }
        public string? FileName { get; set; }
        public string? Url { get; set; }
        public long Size { get; set; }
        public string? ErrorMessage { get; set; }

        public static FileResolveResult SuccessResult(string originalPath, string resolvedPath,
            string fileName, string? url, long size) => new()
            {
                Success = true,
                OriginalPath = originalPath,
                ResolvedPath = resolvedPath,
                FileName = fileName,
                Url = url,
                Size = size
            };

        public static FileResolveResult FailureResult(string originalPath, string error) => new()
        {
            Success = false,
            OriginalPath = originalPath,
            ErrorMessage = error
        };
    }

    /// <summary>
    /// Temporary file information
    /// </summary>
    public class TemporaryFileInfo
    {
        public string FilePath { get; set; } = string.Empty;
        public string FileName { get; set; } = string.Empty;
        public string SessionId { get; set; } = string.Empty;
        public long Size { get; set; }
        public string? ContentType { get; set; }
        public DateTime UploadedAt { get; set; }
        public DateTime ExpiresAt { get; set; }
        public bool IsExpired => DateTime.UtcNow > ExpiresAt;
    }
}
