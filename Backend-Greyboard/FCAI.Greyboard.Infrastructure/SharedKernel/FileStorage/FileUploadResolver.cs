// Infrastructure/SharedKernel/FileStorage/FileUploadResolver.cs
using System.Security.Claims;
using FCAI.Greyboard.Application.Abstraction.SharedKernel.Services;
using Greyboard.Application.Abstractions.SharedKernel.Constants;
using Microsoft.AspNetCore.Http;
using Microsoft.Extensions.Logging;
using Microsoft.Extensions.Options;

namespace Greyboard.Infrastructure.SharedKernel.FileStorage;

/// <summary>
/// File upload resolver implementation
/// </summary>
public class FileUploadResolver : IFileUploadResolver
{
    private readonly IFileStorageService _fileStorageService;
    private readonly IHttpContextAccessor _httpContextAccessor;
    private readonly ILogger<FileUploadResolver> _logger;
    private readonly FileStorageSettings _settings;

    public FileUploadResolver(
        IFileStorageService fileStorageService,
        IHttpContextAccessor httpContextAccessor,
        ILogger<FileUploadResolver> logger,
        IOptions<FileStorageSettings> settings)
    {
        _fileStorageService = fileStorageService;
        _httpContextAccessor = httpContextAccessor;
        _logger = logger;
        _settings = settings.Value;
    }

    public Task<string> GetUserNameAsync(CancellationToken cancellationToken = default)
    {
        var user = _httpContextAccessor.HttpContext?.User;

        var userName = user?.FindFirst(SystemConstants.ClaimTypes.UserFullName)?.Value
            ?? user?.FindFirst(SystemConstants.ClaimTypes.UserName)?.Value
            ?? user?.FindFirst(ClaimTypes.Name)?.Value
            ?? SystemConstants.AnonymousUser;

        return Task.FromResult(userName);
    }

    public Task<string?> GetUserIdAsync(CancellationToken cancellationToken = default)
    {
        var user = _httpContextAccessor.HttpContext?.User;

        var userId = user?.FindFirst(SystemConstants.ClaimTypes.UserId)?.Value
            ?? user?.FindFirst(ClaimTypes.NameIdentifier)?.Value;

        return Task.FromResult(userId);
    }

    public async Task<FileResolveResult> ResolveTemporaryUploadAsync(TemporaryUploadResolveRequest request,
        CancellationToken cancellationToken = default)
    {
        try
        {
            // Validate temporary file exists
            if (!await _fileStorageService.FileExistsAsync(request.TemporaryFilePath, cancellationToken))
            {
                _logger.LogWarning("Temporary file not found: {Path}", request.TemporaryFilePath);
                return FileResolveResult.FailureResult(request.TemporaryFilePath, "Temporary file not found.");
            }

            // Determine destination path
            var fileName = request.NewFileName ?? Path.GetFileName(request.TemporaryFilePath);
            var destinationPath = BuildDestinationPath(request.DestinationContainer, request.DestinationSubFolder, fileName);

            // Move file to permanent location
            var result = await _fileStorageService.MoveFileAsync(
                request.TemporaryFilePath,
                destinationPath,
                cancellationToken);

            if (result == null || !result.Success)
            {
                if (request.DeleteOnFailure)
                {
                    await _fileStorageService.DeleteFileAsync(request.TemporaryFilePath, cancellationToken);
                }
                return FileResolveResult.FailureResult(request.TemporaryFilePath, result?.ErrorMessage ?? "Failed to move file.");
            }

            _logger.LogInformation("Resolved temporary upload: {TempPath} -> {DestPath}",
                request.TemporaryFilePath, destinationPath);

            return FileResolveResult.SuccessResult(
                request.TemporaryFilePath,
                result.FilePath!,
                result.FileName!,
                result.Url,
                result.Size);
        }
        catch (Exception ex)
        {
            _logger.LogError(ex, "Failed to resolve temporary upload: {Path}", request.TemporaryFilePath);

            if (request.DeleteOnFailure)
            {
                await _fileStorageService.DeleteFileAsync(request.TemporaryFilePath, cancellationToken);
            }

            return FileResolveResult.FailureResult(request.TemporaryFilePath, ex.Message);
        }
    }

    public async Task<IEnumerable<FileResolveResult>> ResolveTemporaryUploadsAsync(
        IEnumerable<TemporaryUploadResolveRequest> requests, CancellationToken cancellationToken = default)
    {
        var results = new List<FileResolveResult>();

        foreach (var request in requests)
        {
            var result = await ResolveTemporaryUploadAsync(request, cancellationToken);
            results.Add(result);
        }

        return results;
    }

    public async Task<int> CleanupTemporaryFilesAsync(string sessionId, CancellationToken cancellationToken = default)
    {
        try
        {
            var tempPath = GetTemporaryPath(sessionId);
            var files = await _fileStorageService.ListFilesAsync(tempPath, cancellationToken: cancellationToken);

            var filePaths = files.Select(f => f.Path).ToList();
            var deletedCount = await _fileStorageService.DeleteFilesAsync(filePaths, cancellationToken);

            _logger.LogInformation("Cleaned up {Count} temporary files for session {SessionId}", deletedCount, sessionId);

            return deletedCount;
        }
        catch (Exception ex)
        {
            _logger.LogError(ex, "Failed to cleanup temporary files for session {SessionId}", sessionId);
            return 0;
        }
    }

    public async Task<int> CleanupExpiredTemporaryFilesAsync(TimeSpan maxAge, CancellationToken cancellationToken = default)
    {
        try
        {
            var tempPath = _settings.TempPath;
            var files = await _fileStorageService.ListFilesAsync(tempPath, cancellationToken: cancellationToken);

            var cutoffTime = DateTime.UtcNow.Subtract(maxAge);
            var expiredFiles = files.Where(f => f.CreatedAt < cutoffTime).Select(f => f.Path).ToList();

            var deletedCount = await _fileStorageService.DeleteFilesAsync(expiredFiles, cancellationToken);

            _logger.LogInformation("Cleaned up {Count} expired temporary files older than {MaxAge}", deletedCount, maxAge);

            return deletedCount;
        }
        catch (Exception ex)
        {
            _logger.LogError(ex, "Failed to cleanup expired temporary files");
            return 0;
        }
    }

    public async Task<bool> ValidateTemporaryFileAsync(string tempFilePath, CancellationToken cancellationToken = default)
    {
        return await _fileStorageService.FileExistsAsync(tempFilePath, cancellationToken);
    }

    public async Task<TemporaryFileInfo?> GetTemporaryFileInfoAsync(string tempFilePath, CancellationToken cancellationToken = default)
    {
        var fileInfo = await _fileStorageService.GetFileInfoAsync(tempFilePath, cancellationToken);

        if (fileInfo == null)
        {
            return null;
        }

        // Extract session ID from path
        var pathParts = tempFilePath.Split(Path.DirectorySeparatorChar, '/');
        var sessionId = pathParts.Length > 1 ? pathParts[^2] : string.Empty;

        return new TemporaryFileInfo
        {
            FilePath = tempFilePath,
            FileName = fileInfo.Name,
            SessionId = sessionId,
            Size = fileInfo.Size,
            ContentType = fileInfo.ContentType,
            UploadedAt = fileInfo.CreatedAt,
            ExpiresAt = fileInfo.CreatedAt.AddHours(24) // Default 24-hour expiry
        };
    }

    public string GenerateSessionId()
    {
        return $"{DateTime.UtcNow:yyyyMMdd}_{Guid.NewGuid():N}";
    }

    public string GetTemporaryPath(string sessionId)
    {
        return Path.Combine(_settings.TempPath, sessionId);
    }

    private static string BuildDestinationPath(string container, string? subFolder, string fileName)
    {
        var pathParts = new List<string> { container };

        if (!string.IsNullOrEmpty(subFolder))
        {
            pathParts.Add(subFolder);
        }

        pathParts.Add(fileName);

        return Path.Combine(pathParts.ToArray());
    }
}