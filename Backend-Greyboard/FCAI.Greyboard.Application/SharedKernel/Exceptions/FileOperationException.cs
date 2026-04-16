// Application/SharedKernel/Exceptions/FileOperationException.cs
namespace Greyboard.Application.SharedKernel.Exceptions;

/// <summary>
/// Exception thrown when file operations fail
/// </summary>
public class FileOperationException : ApplicationExceptionBase
{
    public string? FileName { get; }
    public string? Operation { get; }

    public FileOperationException(string message)
        : base(message, "FILE_OPERATION_ERROR") { }

    public FileOperationException(string operation, string fileName, string message)
        : base(message, "FILE_OPERATION_ERROR")
    {
        Operation = operation;
        FileName = fileName;
    }

    public FileOperationException(string message, Exception innerException)
        : base(message, "FILE_OPERATION_ERROR", innerException) { }

    public static FileOperationException UploadFailed(string fileName, string reason)
        => new("Upload", fileName, $"Failed to upload file '{fileName}': {reason}");

    public static FileOperationException DownloadFailed(string fileName, string reason)
        => new("Download", fileName, $"Failed to download file '{fileName}': {reason}");

    public static FileOperationException DeleteFailed(string fileName, string reason)
        => new("Delete", fileName, $"Failed to delete file '{fileName}': {reason}");

    public static FileOperationException InvalidFileType(string fileName, IEnumerable<string> allowedTypes)
        => new("Validation", fileName, $"File type for '{fileName}' is not allowed. Allowed types: {string.Join(", ", allowedTypes)}");

    public static FileOperationException FileTooLarge(string fileName, long maxSize)
        => new("Validation", fileName, $"File '{fileName}' exceeds the maximum allowed size of {maxSize / (1024 * 1024)}MB.");

    public static FileOperationException FileNotFound(string fileName)
        => new("Access", fileName, $"File '{fileName}' was not found.");
}