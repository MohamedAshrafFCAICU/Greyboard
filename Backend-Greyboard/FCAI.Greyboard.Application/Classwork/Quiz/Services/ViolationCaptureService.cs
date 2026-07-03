using FCAI.Greyboard.Domain.Repositories;
using Greyboard.Application.Abstractions.CourseManagement.DTOs;
using Greyboard.Application.Abstractions.CourseManagement.Services;
using Greyboard.Application.CourseManagement.Helpers;
using Greyboard.Application.SharedKernel.Exceptions;
using Microsoft.Extensions.Logging;
using Microsoft.Extensions.Options;

namespace Greyboard.Application.CourseManagement.Services;

public class ViolationCaptureService : IViolationCaptureService
{
    private readonly IUnitOfWork _unitOfWork;
    private readonly ICourseEnrollmentRepository _enrollmentRepository;
    private readonly ViolationCaptureSettings _settings;
    private readonly ILogger<ViolationCaptureService> _logger;

    private static readonly HashSet<string> AllowedExtensions = new(StringComparer.OrdinalIgnoreCase)
    {
        ".jpg", ".jpeg", ".png", ".bmp", ".gif"
    };

    public ViolationCaptureService(
        IUnitOfWork unitOfWork,
        ICourseEnrollmentRepository enrollmentRepository,
        IOptions<ViolationCaptureSettings> settings,
        ILogger<ViolationCaptureService> logger)
    {
        _unitOfWork = unitOfWork;
        _enrollmentRepository = enrollmentRepository;
        _settings = settings.Value;
        _logger = logger;
    }

    public async Task<List<ViolationCaptureResponse>> GetViolationCapturesAsync(
        Guid courseId, Guid userId, Guid quizId, CancellationToken cancellationToken = default)
    {
        var course = await CourseHelper.GetCourseOrThrowAsync(_unitOfWork, courseId, cancellationToken);
        var enrollment = await CourseHelper.GetEnrollmentIfNotCreatorAsync(_enrollmentRepository, course, userId, cancellationToken);
        CourseHelper.EnsureCreatorOrInstructorAccess(course, userId, enrollment);

        var directoryPath = _settings.BasePath;

        if (!Directory.Exists(directoryPath))
        {
            _logger.LogWarning("Violation captures directory not found at {Path}", directoryPath);
            return [];
        }

        var files = Directory.GetFiles(directoryPath)
            .Where(f => AllowedExtensions.Contains(Path.GetExtension(f)))
            .Select(f => new FileInfo(f))
            .OrderByDescending(f => f.LastWriteTimeUtc)
            .ToList();

        var result = files.Select(f => new ViolationCaptureResponse
        {
            FileName = f.Name,
            ViolationType = ParseViolationType(f.Name),
            FileSizeBytes = f.Length,
            DownloadUrl = $"/api/courses/{courseId}/quizzes/{quizId}/violation-captures/{Uri.EscapeDataString(f.Name)}"
        }).ToList();

        return result;
    }

    public async Task<(byte[] Content, string ContentType, string FileName)> GetViolationCaptureFileAsync(
        Guid courseId, Guid userId, Guid quizId, string fileName, CancellationToken cancellationToken = default)
    {
        var course = await CourseHelper.GetCourseOrThrowAsync(_unitOfWork, courseId, cancellationToken);
        var enrollment = await CourseHelper.GetEnrollmentIfNotCreatorAsync(_enrollmentRepository, course, userId, cancellationToken);
        CourseHelper.EnsureCreatorOrInstructorAccess(course, userId, enrollment);

        var sanitizedFileName = Path.GetFileName(fileName);
        var extension = Path.GetExtension(sanitizedFileName);

        if (!AllowedExtensions.Contains(extension))
            throw new BadRequestException("Invalid file type requested.");

        var filePath = Path.Combine(_settings.BasePath, sanitizedFileName);

        if (!File.Exists(filePath))
            throw new NotFoundException($"Violation capture file '{sanitizedFileName}' was not found.");

        var content = await File.ReadAllBytesAsync(filePath, cancellationToken);
        var contentType = GetContentType(extension);

        return (content, contentType, sanitizedFileName);
    }

    private static string ParseViolationType(string fileName)
    {
        var nameWithoutExtension = Path.GetFileNameWithoutExtension(fileName);
        var parts = nameWithoutExtension.Split('_');

        if (parts.Length < 2)
            return "UNKNOWN";

        // Filenames follow patterns like:
        // GAZE_AWAY_000013_929_02fe31.jpg (two-word type)
        // FACE_DISAPPEARED_20260703_143558_528464_0000_e8bbf9.jpg (two-word type)
        // OBJECT_DETECTED_000047_785_80e5de.jpg (two-word type)
        // MOUTH_MOVING_20260703_143620_915112_0000_1054e7.jpg (two-word type)
        return $"{parts[0]}_{parts[1]}";
    }

    private static string GetContentType(string extension)
    {
        return extension.ToLowerInvariant() switch
        {
            ".jpg" or ".jpeg" => "image/jpeg",
            ".png" => "image/png",
            ".bmp" => "image/bmp",
            ".gif" => "image/gif",
            _ => "application/octet-stream"
        };
    }
}
