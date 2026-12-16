
using FCAI.Greyboard.Application.Abstraction.SharedKernel.Services;
using Microsoft.Extensions.Logging;
using Microsoft.Extensions.Options;
using FileInfo = FCAI.Greyboard.Application.Abstraction.SharedKernel.Services.FileInfo;

namespace Greyboard.Infrastructure.SharedKernel.FileStorage;

public class LocalFileStorageService : IFileStorageService
{
    private readonly FileStorageSettings _settings;
    private readonly ILogger<LocalFileStorageService> _logger;

    public LocalFileStorageService(
        IOptions<FileStorageSettings> settings,
        ILogger<LocalFileStorageService> logger)
    {
        _settings = settings.Value;
        _logger = logger;
        EnsureDirectoryExists(_settings.BasePath);
    }

    public async Task<FileStorageResult> SaveFileAsync(Stream stream, string fileName, string containerName,
        FileStorageOptions? options = null, CancellationToken cancellationToken = default)
    {
        try
        {
            var (finalPath, finalFileName) = PrepareFilePath(fileName, containerName, options);

            EnsureDirectoryExists(Path.GetDirectoryName(finalPath)!);

            await using var fileStream = new FileStream(finalPath, FileMode.Create, FileAccess.Write);
            await stream.CopyToAsync(fileStream, cancellationToken);

            var fileSize = new System.IO.FileInfo(finalPath).Length;
            var relativePath = GetRelativePath(finalPath);

            _logger.LogInformation("File saved successfully: {FileName} at {Path}", finalFileName, relativePath);

            return FileStorageResult.SuccessResult(
                relativePath,
                finalFileName,
                GetFileUrl(relativePath),
                fileSize,
                options?.ContentType ?? GetContentType(fileName));
        }
        catch (Exception ex)
        {
            _logger.LogError(ex, "Failed to save file {FileName}", fileName);
            return FileStorageResult.FailureResult($"Failed to save file: {ex.Message}");
        }
    }

    public async Task<FileStorageResult> SaveFileAsync(byte[] content, string fileName, string containerName,
        FileStorageOptions? options = null, CancellationToken cancellationToken = default)
    {
        using var stream = new MemoryStream(content);
        return await SaveFileAsync(stream, fileName, containerName, options, cancellationToken);
    }

    public async Task<IEnumerable<FileStorageResult>> UploadTemporaryFilesAsync(
        IEnumerable<FileUploadRequest> files, string sessionId, CancellationToken cancellationToken = default)
    {
        var results = new List<FileStorageResult>();
        var tempContainer = Path.Combine(_settings.TempPath, sessionId);
        EnsureDirectoryExists(tempContainer);

        foreach (var file in files)
        {
            var result = await SaveFileAsync(
                file.Content,
                file.FileName,
                tempContainer,
                new FileStorageOptions
                {
                    ContentType = file.ContentType,
                    Metadata = file.Metadata,
                    GenerateUniqueName = true
                },
                cancellationToken);

            result.OriginalFileName = file.FileName;
            results.Add(result);
        }

        return results;
    }

    public async Task<Stream?> GetFileStreamAsync(string filePath, CancellationToken cancellationToken = default)
    {
        try
        {
            var fullPath = GetFullPath(filePath);

            if (!File.Exists(fullPath))
            {
                _logger.LogWarning("File not found: {FilePath}", filePath);
                return null;
            }

            var memoryStream = new MemoryStream();
            await using var fileStream = new FileStream(fullPath, FileMode.Open, FileAccess.Read);
            await fileStream.CopyToAsync(memoryStream, cancellationToken);
            memoryStream.Position = 0;

            return memoryStream;
        }
        catch (Exception ex)
        {
            _logger.LogError(ex, "Failed to get file stream for {FilePath}", filePath);
            return null;
        }
    }

    public async Task<byte[]?> GetFileAsync(string filePath, CancellationToken cancellationToken = default)
    {
        try
        {
            var fullPath = GetFullPath(filePath);

            if (!File.Exists(fullPath))
            {
                _logger.LogWarning("File not found: {FilePath}", filePath);
                return null;
            }

            return await File.ReadAllBytesAsync(fullPath, cancellationToken);
        }
        catch (Exception ex)
        {
            _logger.LogError(ex, "Failed to get file {FilePath}", filePath);
            return null;
        }
    }

    public Task<FileInfo?> GetFileInfoAsync(string filePath, CancellationToken cancellationToken = default)
    {
        try
        {
            var fullPath = GetFullPath(filePath);

            if (!File.Exists(fullPath))
            {
                return Task.FromResult<FileInfo?>(null);
            }

            var fileInfo = new System.IO.FileInfo(fullPath);

            return Task.FromResult<FileInfo?>(new FileInfo
            {
                Name = fileInfo.Name,
                Path = filePath,
                Size = fileInfo.Length,
                ContentType = GetContentType(fileInfo.Name),
                CreatedAt = fileInfo.CreationTimeUtc,
                ModifiedAt = fileInfo.LastWriteTimeUtc
            });
        }
        catch (Exception ex)
        {
            _logger.LogError(ex, "Failed to get file info for {FilePath}", filePath);
            return Task.FromResult<FileInfo?>(null);
        }
    }

    public async Task<FileDownloadResult?> DownloadFileAsync(string filePath, CancellationToken cancellationToken = default)
    {
        try
        {
            var fullPath = GetFullPath(filePath);

            if (!File.Exists(fullPath))
            {
                _logger.LogWarning("File not found for download: {FilePath}", filePath);
                return null;
            }

            var fileInfo = new System.IO.FileInfo(fullPath);
            var content = await File.ReadAllBytesAsync(fullPath, cancellationToken);

            return new FileDownloadResult
            {
                Content = content,
                FileName = fileInfo.Name,
                ContentType = GetContentType(fileInfo.Name),
                Size = fileInfo.Length
            };
        }
        catch (Exception ex)
        {
            _logger.LogError(ex, "Failed to download file {FilePath}", filePath);
            return null;
        }
    }

    public Task<FileStreamDownloadResult?> OpenReadStreamAsync(string filePath, CancellationToken cancellationToken = default)
    {
        try
        {
            var fullPath = GetFullPath(filePath);

            if (!File.Exists(fullPath))
            {
                _logger.LogWarning("File not found for streaming download: {FilePath}", filePath);
                return Task.FromResult<FileStreamDownloadResult?>(null);
            }

            var fileInfo = new System.IO.FileInfo(fullPath);
            var stream = new FileStream(
                fullPath,
                FileMode.Open,
                FileAccess.Read,
                FileShare.Read,
                bufferSize: 65536,
                useAsync: true);

            return Task.FromResult<FileStreamDownloadResult?>(new FileStreamDownloadResult
            {
                Content = stream,
                FileName = fileInfo.Name,
                ContentType = GetContentType(fileInfo.Name),
                Size = fileInfo.Length
            });
        }
        catch (Exception ex)
        {
            _logger.LogError(ex, "Failed to open read stream for file {FilePath}", filePath);
            return Task.FromResult<FileStreamDownloadResult?>(null);
        }
    }

    public Task<bool> DeleteFileAsync(string filePath, CancellationToken cancellationToken = default)
    {
        try
        {
            var fullPath = GetFullPath(filePath);

            if (!File.Exists(fullPath))
            {
                _logger.LogWarning("File not found for deletion: {FilePath}", filePath);
                return Task.FromResult(false);
            }

            File.Delete(fullPath);
            _logger.LogInformation("File deleted: {FilePath}", filePath);

            return Task.FromResult(true);
        }
        catch (Exception ex)
        {
            _logger.LogError(ex, "Failed to delete file {FilePath}", filePath);
            return Task.FromResult(false);
        }
    }

    public async Task<int> DeleteFilesAsync(IEnumerable<string> filePaths, CancellationToken cancellationToken = default)
    {
        var deletedCount = 0;

        foreach (var filePath in filePaths)
        {
            if (await DeleteFileAsync(filePath, cancellationToken))
            {
                deletedCount++;
            }
        }

        return deletedCount;
    }

    public async Task<FileStorageResult?> MoveFileAsync(string sourcePath, string destinationPath,
        CancellationToken cancellationToken = default)
    {
        try
        {
            var fullSourcePath = GetFullPath(sourcePath);
            var fullDestPath = GetFullPath(destinationPath);

            if (!File.Exists(fullSourcePath))
            {
                _logger.LogWarning("Source file not found for move: {SourcePath}", sourcePath);
                return null;
            }

            EnsureDirectoryExists(Path.GetDirectoryName(fullDestPath)!);

            File.Move(fullSourcePath, fullDestPath, true);

            var fileInfo = new System.IO.FileInfo(fullDestPath);

            _logger.LogInformation("File moved from {Source} to {Destination}", sourcePath, destinationPath);

            return FileStorageResult.SuccessResult(
                destinationPath,
                fileInfo.Name,
                GetFileUrl(destinationPath),
                fileInfo.Length,
                GetContentType(fileInfo.Name));
        }
        catch (Exception ex)
        {
            _logger.LogError(ex, "Failed to move file from {Source} to {Destination}", sourcePath, destinationPath);
            return null;
        }
    }

    public async Task<FileStorageResult?> MoveFileOnSuccessOrDeleteAsync(string tempPath, string permanentPath,
        bool success, CancellationToken cancellationToken = default)
    {
        if (success)
        {
            return await MoveFileAsync(tempPath, permanentPath, cancellationToken);
        }
        else
        {
            await DeleteFileAsync(tempPath, cancellationToken);
            return null;
        }
    }

    public async Task<FileStorageResult?> CopyFileAsync(string sourcePath, string destinationPath,
        CancellationToken cancellationToken = default)
    {
        try
        {
            var fullSourcePath = GetFullPath(sourcePath);
            var fullDestPath = GetFullPath(destinationPath);

            if (!File.Exists(fullSourcePath))
            {
                _logger.LogWarning("Source file not found for copy: {SourcePath}", sourcePath);
                return null;
            }

            EnsureDirectoryExists(Path.GetDirectoryName(fullDestPath)!);

            File.Copy(fullSourcePath, fullDestPath, true);

            var fileInfo = new System.IO.FileInfo(fullDestPath);

            _logger.LogInformation("File copied from {Source} to {Destination}", sourcePath, destinationPath);

            return FileStorageResult.SuccessResult(
                destinationPath,
                fileInfo.Name,
                GetFileUrl(destinationPath),
                fileInfo.Length,
                GetContentType(fileInfo.Name));
        }
        catch (Exception ex)
        {
            _logger.LogError(ex, "Failed to copy file from {Source} to {Destination}", sourcePath, destinationPath);
            return null;
        }
    }

    public Task<bool> FileExistsAsync(string filePath, CancellationToken cancellationToken = default)
    {
        var fullPath = GetFullPath(filePath);
        return Task.FromResult(File.Exists(fullPath));
    }

    public Task<string?> GetSignedUrlAsync(string filePath, TimeSpan expiry, CancellationToken cancellationToken = default)
    {
        return Task.FromResult<string?>(GetFileUrl(filePath));
    }

    public Task<IEnumerable<FileInfo>> ListFilesAsync(string containerName, string? prefix = null,
        CancellationToken cancellationToken = default)
    {
        try
        {
            var containerPath = Path.Combine(_settings.BasePath, containerName);

            if (!Directory.Exists(containerPath))
            {
                return Task.FromResult<IEnumerable<FileInfo>>([]);
            }

            var searchPattern = string.IsNullOrEmpty(prefix) ? "*" : $"{prefix}*";
            var files = Directory.GetFiles(containerPath, searchPattern, SearchOption.AllDirectories);

            var fileInfos = files.Select(f =>
            {
                var info = new System.IO.FileInfo(f);
                return new FileInfo
                {
                    Name = info.Name,
                    Path = GetRelativePath(f),
                    Size = info.Length,
                    ContentType = GetContentType(info.Name),
                    CreatedAt = info.CreationTimeUtc,
                    ModifiedAt = info.LastWriteTimeUtc
                };
            });

            return Task.FromResult(fileInfos);
        }
        catch (Exception ex)
        {
            _logger.LogError(ex, "Failed to list files in container {Container}", containerName);
            return Task.FromResult<IEnumerable<FileInfo>>([]);
        }
    }

    public async Task<byte[]> ConvertStreamToBytesAsync(Stream stream, CancellationToken cancellationToken = default)
    {
        if (stream is MemoryStream memoryStream)
        {
            return memoryStream.ToArray();
        }

        using var ms = new MemoryStream();
        await stream.CopyToAsync(ms, cancellationToken);
        return ms.ToArray();
    }

    #region Helper Methods
    private (string FullPath, string FileName) PrepareFilePath(string fileName, string containerName, FileStorageOptions? options)
    {
        var finalFileName = options?.GenerateUniqueName == true
            ? $"{Guid.NewGuid()}_{Path.GetFileName(fileName)}"
            : Path.GetFileName(fileName);

        var containerPath = containerName.StartsWith(_settings.BasePath)
            ? containerName
            : Path.Combine(_settings.BasePath, containerName);

        if (!string.IsNullOrEmpty(options?.SubFolder))
        {
            containerPath = Path.Combine(containerPath, options.SubFolder);
        }

        var fullPath = Path.Combine(containerPath, finalFileName);

        if (!options?.OverwriteExisting == true && File.Exists(fullPath))
        {
            var nameWithoutExt = Path.GetFileNameWithoutExtension(finalFileName);
            var ext = Path.GetExtension(finalFileName);
            var counter = 1;

            while (File.Exists(fullPath))
            {
                finalFileName = $"{nameWithoutExt}_{counter}{ext}";
                fullPath = Path.Combine(containerPath, finalFileName);
                counter++;
            }
        }

        return (fullPath, finalFileName);
    }

    private string GetFullPath(string relativePath)
    {
        var cleanPath = RemoveBaseUrl(relativePath);
        cleanPath = RemoveBasePath(cleanPath);

        if (Path.IsPathRooted(cleanPath))
        {
            return cleanPath;
        }

        return Path.Combine(_settings.BasePath, cleanPath);
    }

    private string GetRelativePath(string fullPath)
    {
        if (fullPath.StartsWith(_settings.BasePath))
        {
            return fullPath.Substring(_settings.BasePath.Length).TrimStart(Path.DirectorySeparatorChar);
        }
        return fullPath;
    }

    private string? GetFileUrl(string relativePath)
    {
        if (string.IsNullOrEmpty(_settings.BaseUrl))
        {
            return null;
        }
        return $"{_settings.BaseUrl.TrimEnd('/')}/{relativePath.Replace('\\', '/')}";
    }

    private static void EnsureDirectoryExists(string path)
    {
        if (!Directory.Exists(path))
        {
            Directory.CreateDirectory(path);
        }
    }

    private static string GetContentType(string fileName)
    {
        var ext = Path.GetExtension(fileName).ToLowerInvariant();
        return ext switch
        {
            ".pdf" => "application/pdf",
            ".doc" => "application/msword",
            ".docx" => "application/vnd.openxmlformats-officedocument.wordprocessingml.document",
            ".xls" => "application/vnd.ms-excel",
            ".xlsx" => "application/vnd.openxmlformats-officedocument.spreadsheetml.sheet",
            ".ppt" => "application/vnd.ms-powerpoint",
            ".pptx" => "application/vnd.openxmlformats-officedocument.presentationml.presentation",
            ".txt" => "text/plain",
            ".csv" => "text/csv",
            ".json" => "application/json",
            ".xml" => "application/xml",
            ".html" => "text/html",
            ".css" => "text/css",
            ".js" => "application/javascript",
            ".jpg" or ".jpeg" => "image/jpeg",
            ".png" => "image/png",
            ".gif" => "image/gif",
            ".bmp" => "image/bmp",
            ".webp" => "image/webp",
            ".svg" => "image/svg+xml",
            ".mp4" => "video/mp4",
            ".avi" => "video/x-msvideo",
            ".mov" => "video/quicktime",
            ".webm" => "video/webm",
            ".mp3" => "audio/mpeg",
            ".wav" => "audio/wav",
            ".ogg" => "audio/ogg",
            ".zip" => "application/zip",
            ".rar" => "application/x-rar-compressed",
            ".7z" => "application/x-7z-compressed",
            _ => "application/octet-stream"
        };
    }

    private string RemoveBaseUrl(string path)
    {
        if (string.IsNullOrEmpty(path) || string.IsNullOrEmpty(_settings.BaseUrl))
        {
            return path;
        }

        var normalizedPath = path.Replace('\\', '/');
        var normalizedBaseUrl = _settings.BaseUrl.TrimEnd('/');

        if (normalizedPath.Equals(normalizedBaseUrl, StringComparison.OrdinalIgnoreCase) ||
            normalizedPath.StartsWith(normalizedBaseUrl + "/", StringComparison.OrdinalIgnoreCase))
        {
            return normalizedPath.Substring(normalizedBaseUrl.Length).TrimStart('/');
        }

        return path;
    }

    private string RemoveBasePath(string path)
    {
        if (string.IsNullOrEmpty(path) || string.IsNullOrEmpty(_settings.BasePath))
        {
            return path;
        }

        var normalizedPath = path.Replace('\\', '/');
        var normalizedBasePath = _settings.BasePath.Replace('\\', '/').TrimEnd('/');

        if (normalizedPath.Equals(normalizedBasePath, StringComparison.OrdinalIgnoreCase) ||
            normalizedPath.StartsWith(normalizedBasePath + "/", StringComparison.OrdinalIgnoreCase))
        {
            return normalizedPath.Substring(normalizedBasePath.Length).TrimStart('/');
        }

        return path;
    }

    #endregion
}


public class FileStorageSettings
{
    public string BasePath { get; set; } = "wwwroot/uploads";
    public string TempPath { get; set; } = "wwwroot/uploads/temp";
    public string BaseUrl { get; set; } = "/uploads";
    public long MaxFileSizeBytes { get; set; } = 50 * 1024 * 1024; // 50MB
    public string[] AllowedExtensions { get; set; } = [];
}