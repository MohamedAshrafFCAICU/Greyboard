using FCAI.Greyboard.Domain.Entities.Classwork.Quiz;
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
        Guid courseId, Guid userId, Guid quizId, Guid? submissionId, CancellationToken cancellationToken = default)
    {
        var course = await CourseHelper.GetCourseOrThrowAsync(_unitOfWork, courseId, cancellationToken);
        var enrollment = await CourseHelper.GetEnrollmentIfNotCreatorAsync(_enrollmentRepository, course, userId, cancellationToken);
        CourseHelper.EnsureCreatorOrInstructorAccess(course, userId, enrollment);

        HashSet<string> submissionIds;

        if (submissionId.HasValue)
        {
            var exists = await _unitOfWork.Repository<QuizSubmission, Guid>()
                .ExistsAsync(s => s.Id == submissionId.Value && s.QuizId == quizId && !s.IsDeleted, cancellationToken);
            if (!exists)
            {
                throw new BadRequestException("The specified submission ID does not belong to this quiz.");
            }
            submissionIds = new HashSet<string> { submissionId.Value.ToString() };
        }
        else
        {
            var submissions = await _unitOfWork.Repository<QuizSubmission, Guid>()
                .GetAsync(s => s.QuizId == quizId && !s.IsDeleted, cancellationToken);
            submissionIds = submissions.Select(s => s.Id.ToString()).ToHashSet();
        }

        var directoryPath = _settings.BasePath;

        if (!Directory.Exists(directoryPath))
        {
            _logger.LogWarning("Violation captures directory not found at {Path}", directoryPath);
            return [];
        }

        var files = Directory.GetFiles(directoryPath)
            .Where(f => AllowedExtensions.Contains(Path.GetExtension(f)))
            .Select(f => new FileInfo(f))
            .Where(f =>
            {
                var parts = f.Name.Split('_');
                return parts.Length > 0 && submissionIds.Contains(parts[0]);
            })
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

        var parts = Path.GetFileNameWithoutExtension(sanitizedFileName).Split('_');
        if (parts.Length > 0 && Guid.TryParse(parts[0], out var parsedSubId))
        {
            var submissions = await _unitOfWork.Repository<QuizSubmission, Guid>()
                .GetAsync(s => s.QuizId == quizId && !s.IsDeleted, cancellationToken);
            var submissionIds = submissions.Select(s => s.Id).ToHashSet();
            if (!submissionIds.Contains(parsedSubId))
            {
                throw new ForbiddenException("You do not have permission to access screenshots from this submission.");
            }
        }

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

        if (parts.Length >= 3 && Guid.TryParse(parts[0], out _))
        {
            return $"{parts[1]}_{parts[2]}";
        }
        else if (parts.Length >= 2)
        {
            return $"{parts[0]}_{parts[1]}";
        }

        return "UNKNOWN";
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
