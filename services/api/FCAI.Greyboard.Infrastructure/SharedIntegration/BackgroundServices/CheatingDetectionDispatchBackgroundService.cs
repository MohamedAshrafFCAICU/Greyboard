using System.Net;
using System.Net.Http.Headers;
using System.Text;
using System.Text.Json;
using FCAI.Greyboard.Application.Abstraction.SharedKernel.Services;
using Greyboard.Infrastructure.SharedIntegration.Abstractions;
using Greyboard.Infrastructure.SharedIntegration.Messages;
using Greyboard.Infrastructure.SharedIntegration.Settings;
using Microsoft.Extensions.DependencyInjection;
using Microsoft.Extensions.Hosting;
using Microsoft.Extensions.Logging;

namespace Greyboard.Infrastructure.SharedIntegration.BackgroundServices;

public class CheatingDetectionDispatchBackgroundService : BackgroundService
{
    private static readonly JsonSerializerOptions JsonOptions = new()
    {
        PropertyNamingPolicy = JsonNamingPolicy.CamelCase,
        PropertyNameCaseInsensitive = true
    };

    private readonly Services.CheatingDetectionDispatchQueue _queue;
    private readonly CheatingDetectionServiceSettings _settings;
    private readonly ICheatingDetectionResultProcessor _resultProcessor;
    private readonly IServiceScopeFactory _scopeFactory;
    private readonly ILogger<CheatingDetectionDispatchBackgroundService> _logger;
    private readonly HttpClient _httpClient;

    public CheatingDetectionDispatchBackgroundService(
        Services.CheatingDetectionDispatchQueue queue,
        CheatingDetectionServiceSettings settings,
        ICheatingDetectionResultProcessor resultProcessor,
        IServiceScopeFactory scopeFactory,
        ILogger<CheatingDetectionDispatchBackgroundService> logger)
    {
        _queue = queue;
        _settings = settings;
        _resultProcessor = resultProcessor;
        _scopeFactory = scopeFactory;
        _logger = logger;

        var handler = new SocketsHttpHandler
        {
            PooledConnectionLifetime = TimeSpan.FromMinutes(2)
        };
        _httpClient = new HttpClient(handler)
        {
            Timeout = TimeSpan.FromSeconds(Math.Max(30, _settings.TimeoutSeconds))
        };
    }

    protected override async Task ExecuteAsync(CancellationToken stoppingToken)
    {
        _logger.LogInformation("CheatingDetectionDispatchBackgroundService started.");

        await foreach (var message in _queue.ReadAllAsync(stoppingToken))
        {
            try
            {
                await DispatchViaHttpAsync(message, stoppingToken);
            }
            catch (OperationCanceledException) when (stoppingToken.IsCancellationRequested)
            {
                break;
            }
            catch (Exception ex)
            {
                _logger.LogError(
                    ex,
                    "Unhandled error dispatching cheating detection HTTP job for submission {SubmissionId}",
                    message.QuizSubmissionId);
            }
        }

        _logger.LogInformation("CheatingDetectionDispatchBackgroundService stopped.");
    }

    private async Task DispatchViaHttpAsync(CheatingDetectionMessage message, CancellationToken cancellationToken)
    {
        if (string.IsNullOrWhiteSpace(_settings.BaseUrl))
        {
            _logger.LogWarning(
                "CheatingDetectionServiceSettings:BaseUrl is not configured. Skipping HTTP dispatch for submission {SubmissionId}.",
                message.QuizSubmissionId);
            return;
        }

        using var scope = _scopeFactory.CreateScope();
        var fileStorage = scope.ServiceProvider.GetRequiredService<IFileStorageService>();

        var videoBytes = await fileStorage.GetFileAsync(message.VideoPath, cancellationToken);
        if (videoBytes is null || videoBytes.Length == 0)
        {
            _logger.LogWarning(
                "Quiz video not found on storage at '{VideoPath}' for submission {SubmissionId}.",
                message.VideoPath,
                message.QuizSubmissionId);
            return;
        }

        var fileName = Path.GetFileName(message.VideoPath);
        if (string.IsNullOrWhiteSpace(fileName))
        {
            fileName = $"{message.QuizSubmissionId}.webm";
        }

        var baseUrl = _settings.BaseUrl.TrimEnd('/');
        var useAsyncWebhook = _settings.UseAsyncWebhook && !string.IsNullOrWhiteSpace(_settings.CallbackUrl);
        var endpointUrl = useAsyncWebhook
            ? $"{baseUrl}/api/proctoring/check-async"
            : $"{baseUrl}/api/proctoring/check";
        var healthUrl = $"{baseUrl}/health";

        var maxAttempts = Math.Max(1, _settings.MaxRetries);
        for (var attempt = 1; attempt <= maxAttempts; attempt++)
        {
            try
            {
                using var form = BuildMultipartContent(
                    message,
                    fileName,
                    videoBytes,
                    useAsyncWebhook ? _settings.CallbackUrl.Trim() : null);

                using var request = new HttpRequestMessage(HttpMethod.Post, endpointUrl)
                {
                    Content = form
                };

                if (!string.IsNullOrWhiteSpace(_settings.ApiKey))
                {
                    request.Headers.Add("X-API-Key", _settings.ApiKey);
                }

                _logger.LogInformation(
                    "Sending {Mode} HTTP cheating detection request for quiz submission {SubmissionId} ({Bytes} bytes) to {Endpoint} (attempt {Attempt}/{MaxAttempts})",
                    useAsyncWebhook ? "async webhook" : "sync",
                    message.QuizSubmissionId,
                    videoBytes.Length,
                    endpointUrl,
                    attempt,
                    maxAttempts);

                using var response = await _httpClient.SendAsync(request, cancellationToken);
                var responseBody = await response.Content.ReadAsStringAsync(cancellationToken);

                if (IsTransientStatusCode(response.StatusCode) && attempt < maxAttempts)
                {
                    _logger.LogWarning(
                        "ProctEngine AI returned {StatusCode} on attempt {Attempt}/{MaxAttempts} (likely waking up from cold start). Probing health and retrying...",
                        (int)response.StatusCode,
                        attempt,
                        maxAttempts);

                    await ProbeHealthSafelyAsync(healthUrl, cancellationToken);
                    await Task.Delay(TimeSpan.FromSeconds(10 * attempt), cancellationToken);
                    continue;
                }

                if (!response.IsSuccessStatusCode)
                {
                    _logger.LogError(
                        "ProctEngine AI HTTP check failed for submission {SubmissionId} with status {StatusCode}: {Body}",
                        message.QuizSubmissionId,
                        (int)response.StatusCode,
                        responseBody.Length > 500 ? responseBody[..500] : responseBody);
                    return;
                }

                if (useAsyncWebhook)
                {
                    var ack = JsonSerializer.Deserialize<AsyncProctorAck>(responseBody, JsonOptions);
                    _logger.LogInformation(
                        "ProctEngine AI accepted async job {JobId} for quiz submission {SubmissionId} (HTTP {StatusCode}). Awaiting callback at {CallbackUrl}.",
                        ack?.JobId ?? "unknown",
                        message.QuizSubmissionId,
                        (int)response.StatusCode,
                        _settings.CallbackUrl);
                    return;
                }

                var result = JsonSerializer.Deserialize<CheatingDetectionResultMessage>(responseBody, JsonOptions);
                if (result is not null)
                {
                    await _resultProcessor.ProcessAsync(result, cancellationToken);
                }
                return;
            }
            catch (Exception ex) when (IsTransientException(ex, cancellationToken) && attempt < maxAttempts)
            {
                _logger.LogWarning(
                    ex,
                    "Transient HTTP error calling ProctEngine AI for submission {SubmissionId} (attempt {Attempt}/{MaxAttempts}). Retrying...",
                    message.QuizSubmissionId,
                    attempt,
                    maxAttempts);

                await ProbeHealthSafelyAsync(healthUrl, cancellationToken);
                await Task.Delay(TimeSpan.FromSeconds(10 * attempt), cancellationToken);
            }
        }
    }

    private static MultipartFormDataContent BuildMultipartContent(
        CheatingDetectionMessage message,
        string fileName,
        byte[] videoBytes,
        string? callbackUrl)
    {
        var form = new MultipartFormDataContent();

        var metadataObj = new
        {
            quizSubmissionId = message.QuizSubmissionId,
            quizId = message.QuizId,
            studentUserId = message.StudentUserId,
            userFullName = message.UserFullName,
            studentIdInCourse = message.StudentIdInCourse,
            callbackUrl
        };

        var metadataJson = JsonSerializer.Serialize(metadataObj, JsonOptions);
        form.Add(new StringContent(metadataJson, Encoding.UTF8, "application/json"), "metadata");

        var videoContent = new ByteArrayContent(videoBytes);
        videoContent.Headers.ContentType = new MediaTypeHeaderValue("application/octet-stream");
        form.Add(videoContent, "video", fileName);

        return form;
    }

    private async Task ProbeHealthSafelyAsync(string healthUrl, CancellationToken cancellationToken)
    {
        try
        {
            using var cts = CancellationTokenSource.CreateLinkedTokenSource(cancellationToken);
            cts.CancelAfter(TimeSpan.FromSeconds(15));
            await _httpClient.GetAsync(healthUrl, cts.Token);
        }
        catch
        {
            // Ignore health probe errors; retry loop handles recovery.
        }
    }

    private static bool IsTransientStatusCode(HttpStatusCode statusCode) =>
        statusCode is HttpStatusCode.BadGateway
            or HttpStatusCode.ServiceUnavailable
            or HttpStatusCode.GatewayTimeout
            or HttpStatusCode.TooManyRequests;

    private static bool IsTransientException(Exception ex, CancellationToken cancellationToken) =>
        ex is HttpRequestException || (ex is TaskCanceledException && !cancellationToken.IsCancellationRequested);

    public override void Dispose()
    {
        _httpClient.Dispose();
        base.Dispose();
    }

    private sealed class AsyncProctorAck
    {
        public string? JobId { get; set; }
        public string? Status { get; set; }
    }
}
