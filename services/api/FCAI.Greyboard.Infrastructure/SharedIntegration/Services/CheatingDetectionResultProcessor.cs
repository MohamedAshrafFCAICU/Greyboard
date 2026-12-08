using FCAI.Greyboard.Domain.Entities.Classwork.Quiz;
using FCAI.Greyboard.Domain.Repositories;
using Greyboard.Application.Abstractions.CourseManagement.DTOs;
using Greyboard.Infrastructure.SharedIntegration.Abstractions;
using Greyboard.Infrastructure.SharedIntegration.Messages;
using Microsoft.Extensions.DependencyInjection;
using Microsoft.Extensions.Logging;
using Microsoft.Extensions.Options;

namespace Greyboard.Infrastructure.SharedIntegration.Services;

public class CheatingDetectionResultProcessor : ICheatingDetectionResultProcessor
{
    private static readonly HashSet<string> AllowedImageExtensions = new(StringComparer.OrdinalIgnoreCase)
    {
        ".jpg", ".jpeg", ".png", ".bmp", ".gif"
    };

    private readonly IServiceScopeFactory _scopeFactory;
    private readonly ViolationCaptureSettings _captureSettings;
    private readonly ILogger<CheatingDetectionResultProcessor> _logger;

    public CheatingDetectionResultProcessor(
        IServiceScopeFactory scopeFactory,
        IOptions<ViolationCaptureSettings> captureSettings,
        ILogger<CheatingDetectionResultProcessor> logger)
    {
        _scopeFactory = scopeFactory;
        _captureSettings = captureSettings.Value;
        _logger = logger;
    }

    public async Task<bool> ProcessAsync(CheatingDetectionResultMessage message, CancellationToken cancellationToken = default)
    {
        if (message.QuizSubmissionId == Guid.Empty)
        {
            _logger.LogWarning("Ignoring cheating detection result with empty QuizSubmissionId.");
            return false;
        }

        using var scope = _scopeFactory.CreateScope();
        var unitOfWork = scope.ServiceProvider.GetRequiredService<IUnitOfWork>();

        var submission = await unitOfWork.Repository<QuizSubmission, Guid>()
            .GetByIdAsync(message.QuizSubmissionId, cancellationToken);

        if (submission is null)
        {
            _logger.LogWarning(
                "Quiz submission {SubmissionId} not found when processing cheating detection report.",
                message.QuizSubmissionId);
            return false;
        }

        var normalizedRisk = Math.Clamp(Math.Round(message.RiskScore, 2), 0m, 100m);

        var existingReport = await unitOfWork.Repository<CheatingDetectionReport, Guid>()
            .GetFirstOrDefaultAsync(
                r => r.QuizSubmissionId == message.QuizSubmissionId && !r.IsDeleted,
                cancellationToken);

        if (existingReport is not null)
        {
            var reportForUpdate = await unitOfWork.Repository<CheatingDetectionReport, Guid>()
                .GetByIdForUpdateAsync(existingReport.Id, cancellationToken);

            if (reportForUpdate is not null)
            {
                reportForUpdate.UpdateReport(
                    normalizedRisk,
                    message.SuspiciousBehavior ?? string.Empty,
                    message.DetectedObjects ?? string.Empty,
                    message.ReportJson ?? string.Empty);
            }
        }
        else
        {
            var report = CheatingDetectionReport.Create(
                message.QuizSubmissionId,
                normalizedRisk,
                message.SuspiciousBehavior ?? string.Empty,
                message.DetectedObjects ?? string.Empty,
                message.ReportJson ?? string.Empty);

            await unitOfWork.Repository<CheatingDetectionReport, Guid>()
                .AddAsync(report, cancellationToken);
        }

        var quiz = await unitOfWork.Repository<Quiz, Guid>()
            .GetByIdForUpdateAsync(submission.QuizId, cancellationToken);

        if (quiz is not null)
        {
            var highestRisk = quiz.RiskScore ?? 0;
            if (normalizedRisk > highestRisk)
            {
                quiz.UpdateRiskScore(normalizedRisk);
                unitOfWork.Repository<Quiz, Guid>().Update(quiz);
            }
        }

        await unitOfWork.SaveChangesAsync(cancellationToken);

        await SaveViolationCapturesAsync(message.QuizSubmissionId, message.ViolationCaptures, cancellationToken);

        _logger.LogInformation(
            "Saved cheating detection report for quiz submission {SubmissionId} (RiskScore={RiskScore}, Captures={Captures})",
            message.QuizSubmissionId,
            normalizedRisk,
            message.ViolationCaptures?.Count ?? 0);

        return true;
    }

    private async Task SaveViolationCapturesAsync(
        Guid submissionId,
        List<ViolationCapturePayload>? captures,
        CancellationToken cancellationToken)
    {
        if (captures is null || captures.Count == 0)
        {
            return;
        }

        var baseDir = string.IsNullOrWhiteSpace(_captureSettings.BasePath)
            ? "wwwroot/violation_captures"
            : _captureSettings.BasePath;

        Directory.CreateDirectory(baseDir);

        var savedCount = 0;
        foreach (var capture in captures)
        {
            if (string.IsNullOrWhiteSpace(capture.FileName) || string.IsNullOrWhiteSpace(capture.Base64Content))
            {
                continue;
            }

            var safeName = Path.GetFileName(capture.FileName);
            var ext = Path.GetExtension(safeName);
            if (!AllowedImageExtensions.Contains(ext))
            {
                continue;
            }

            // Ensure filename is prefixed with submissionId so ViolationCaptureService associates it properly
            var expectedPrefix = $"{submissionId}_";
            if (!safeName.StartsWith(expectedPrefix, StringComparison.OrdinalIgnoreCase))
            {
                safeName = $"{expectedPrefix}{safeName}";
            }

            try
            {
                var bytes = Convert.FromBase64String(capture.Base64Content);
                if (bytes.Length == 0 || bytes.Length > 5 * 1024 * 1024)
                {
                    continue;
                }

                var destPath = Path.Combine(baseDir, safeName);
                await File.WriteAllBytesAsync(destPath, bytes, cancellationToken);
                savedCount++;
            }
            catch (Exception ex)
            {
                _logger.LogWarning(ex, "Failed to save violation capture '{FileName}' for submission {SubmissionId}", safeName, submissionId);
            }
        }

        if (savedCount > 0)
        {
            _logger.LogInformation("Saved {Count} violation capture screenshot(s) for submission {SubmissionId}", savedCount, submissionId);
        }
    }
}
