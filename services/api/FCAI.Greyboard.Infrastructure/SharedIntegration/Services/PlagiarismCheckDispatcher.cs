using System.Net;
using System.Net.Http.Headers;
using System.Text;
using System.Text.Json;
using FCAI.Greyboard.Application.Abstraction.SharedKernel.Services;
using Greyboard.Infrastructure.SharedIntegration.Abstractions;
using Greyboard.Infrastructure.SharedIntegration.Messages;
using Greyboard.Infrastructure.SharedIntegration.Settings;
using Microsoft.Extensions.DependencyInjection;
using Microsoft.Extensions.Logging;

namespace Greyboard.Infrastructure.SharedIntegration.Services;

public class PlagiarismCheckDispatcher : IPlagiarismCheckDispatcher, IDisposable
{
    private static readonly JsonSerializerOptions JsonOptions = new()
    {
        PropertyNamingPolicy = JsonNamingPolicy.CamelCase,
        PropertyNameCaseInsensitive = true
    };

    private readonly PlagiarismServiceSettings _plagiarismSettings;
    private readonly MessageBrokerSettings _brokerSettings;
    private readonly IProducer<PlagiarismCheckMessage> _rabbitProducer;
    private readonly IPlagiarismResultProcessor _resultProcessor;
    private readonly IServiceProvider _serviceProvider;
    private readonly ILogger<PlagiarismCheckDispatcher> _logger;
    private readonly HttpClient _httpClient;

    public PlagiarismCheckDispatcher(
        PlagiarismServiceSettings plagiarismSettings,
        MessageBrokerSettings brokerSettings,
        IProducer<PlagiarismCheckMessage> rabbitProducer,
        IPlagiarismResultProcessor resultProcessor,
        IServiceProvider serviceProvider,
        ILogger<PlagiarismCheckDispatcher> logger)
    {
        _plagiarismSettings = plagiarismSettings;
        _brokerSettings = brokerSettings;
        _rabbitProducer = rabbitProducer;
        _resultProcessor = resultProcessor;
        _serviceProvider = serviceProvider;
        _logger = logger;

        var handler = new SocketsHttpHandler
        {
            PooledConnectionLifetime = TimeSpan.FromMinutes(2)
        };
        _httpClient = new HttpClient(handler)
        {
            Timeout = TimeSpan.FromSeconds(Math.Max(30, _plagiarismSettings.TimeoutSeconds))
        };
    }

    public async Task<bool> DispatchAsync(PlagiarismCheckMessage message, CancellationToken cancellationToken = default)
    {
        if (string.Equals(_plagiarismSettings.Mode, "Http", StringComparison.OrdinalIgnoreCase))
        {
            return await DispatchViaHttpAsync(message, cancellationToken);
        }

        if (!_brokerSettings.Enabled)
        {
            _logger.LogWarning(
                "Plagiarism service is configured for RabbitMQ mode, but MessageBrokerSettings:Enabled is false. Skipping assignment {AssignmentId}.",
                message.AssignmentId);
            return false;
        }

        _rabbitProducer.Send(message);
        return true;
    }

    private async Task<bool> DispatchViaHttpAsync(PlagiarismCheckMessage message, CancellationToken cancellationToken)
    {
        if (string.IsNullOrWhiteSpace(_plagiarismSettings.BaseUrl))
        {
            _logger.LogWarning(
                "PlagiarismServiceSettings:BaseUrl is not configured. Skipping HTTP plagiarism check for assignment {AssignmentId}.",
                message.AssignmentId);
            return false;
        }

        var baseUrl = _plagiarismSettings.BaseUrl.TrimEnd('/');
        var useAsyncWebhook = _plagiarismSettings.UseAsyncWebhook
            && !string.IsNullOrWhiteSpace(_plagiarismSettings.CallbackUrl);

        if (_plagiarismSettings.UseAsyncWebhook && string.IsNullOrWhiteSpace(_plagiarismSettings.CallbackUrl))
        {
            _logger.LogWarning(
                "UseAsyncWebhook is enabled, but CallbackUrl is empty. Falling back to synchronous /api/plagiarism/check for assignment {AssignmentId}.",
                message.AssignmentId);
        }

        var endpointUrl = useAsyncWebhook
            ? $"{baseUrl}/api/plagiarism/check-async"
            : $"{baseUrl}/api/plagiarism/check";
        var healthUrl = $"{baseUrl}/health";

        var payloads = await LoadSubmissionFilesAsync(message.SubmissionObjects, cancellationToken);
        var loadedSubmissions = payloads.Count(p => p.Files.Count > 0);
        if (loadedSubmissions < 2)
        {
            _logger.LogWarning(
                "Assignment {AssignmentId} has only {Count} readable submission(s) on storage; at least 2 are required.",
                message.AssignmentId,
                loadedSubmissions);
            return false;
        }

        var maxAttempts = Math.Max(1, _plagiarismSettings.MaxRetries);
        for (var attempt = 1; attempt <= maxAttempts; attempt++)
        {
            try
            {
                using var form = BuildMultipartContent(
                    message,
                    payloads,
                    useAsyncWebhook ? _plagiarismSettings.CallbackUrl.Trim() : null);

                using var request = new HttpRequestMessage(HttpMethod.Post, endpointUrl)
                {
                    Content = form
                };

                if (!string.IsNullOrWhiteSpace(_plagiarismSettings.ApiKey))
                {
                    request.Headers.Add("X-API-Key", _plagiarismSettings.ApiKey);
                }

                _logger.LogInformation(
                    "Sending {Mode} HTTP plagiarism check for assignment {AssignmentId} ({Count} submissions) to {Endpoint} (attempt {Attempt}/{MaxAttempts})",
                    useAsyncWebhook ? "async webhook" : "sync",
                    message.AssignmentId,
                    payloads.Count,
                    endpointUrl,
                    attempt,
                    maxAttempts);

                using var response = await _httpClient.SendAsync(request, cancellationToken);
                var responseBody = await response.Content.ReadAsStringAsync(cancellationToken);

                if (IsTransientStatusCode(response.StatusCode) && attempt < maxAttempts)
                {
                    _logger.LogWarning(
                        "Plagiarism AI service returned {StatusCode} on attempt {Attempt}/{MaxAttempts} (likely waking up from cold start). Probing health and retrying...",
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
                        "Plagiarism AI HTTP check failed for assignment {AssignmentId} with status {StatusCode}: {Body}",
                        message.AssignmentId,
                        (int)response.StatusCode,
                        responseBody.Length > 500 ? responseBody[..500] : responseBody);
                    return false;
                }

                if (useAsyncWebhook)
                {
                    var ack = JsonSerializer.Deserialize<AsyncPlagiarismAck>(responseBody, JsonOptions);
                    _logger.LogInformation(
                        "Plagiarism AI accepted async job {JobId} for assignment {AssignmentId} (HTTP {StatusCode}). Awaiting webhook callback at {CallbackUrl}.",
                        ack?.JobId ?? "unknown",
                        message.AssignmentId,
                        (int)response.StatusCode,
                        _plagiarismSettings.CallbackUrl);
                    return true;
                }

                var result = JsonSerializer.Deserialize<PlagiarismResultMessage>(responseBody, JsonOptions);
                if (result is null)
                {
                    _logger.LogError(
                        "Failed to deserialize plagiarism AI response for assignment {AssignmentId}",
                        message.AssignmentId);
                    return false;
                }

                return await _resultProcessor.ProcessAsync(result, cancellationToken);
            }
            catch (Exception ex) when (IsTransientException(ex, cancellationToken) && attempt < maxAttempts)
            {
                _logger.LogWarning(
                    ex,
                    "Transient HTTP error calling Plagiarism AI for assignment {AssignmentId} on attempt {Attempt}/{MaxAttempts}. Retrying...",
                    message.AssignmentId,
                    attempt,
                    maxAttempts);

                await ProbeHealthSafelyAsync(healthUrl, cancellationToken);
                await Task.Delay(TimeSpan.FromSeconds(10 * attempt), cancellationToken);
            }
            catch (Exception ex)
            {
                _logger.LogError(
                    ex,
                    "Failed to execute HTTP plagiarism check for assignment {AssignmentId}",
                    message.AssignmentId);
                return false;
            }
        }

        return false;
    }

    private async Task<List<SubmissionFilePayload>> LoadSubmissionFilesAsync(
        List<SubmissionObject> submissionObjects,
        CancellationToken cancellationToken)
    {
        using var scope = _serviceProvider.CreateScope();
        var fileStorage = scope.ServiceProvider.GetRequiredService<IFileStorageService>();

        var result = new List<SubmissionFilePayload>();

        foreach (var sub in submissionObjects)
        {
            var payload = new SubmissionFilePayload
            {
                SubmissionId = sub.SubmissionId,
                StudentIdInCourse = sub.StudentIdInCourse,
                FileExtension = sub.FileExtension
            };

            var pathsToLoad = sub.FilePaths.Count > 0
                ? sub.FilePaths
                : (!string.IsNullOrWhiteSpace(sub.Path) ? [sub.Path] : []);

            foreach (var filePath in pathsToLoad)
            {
                var bytes = await fileStorage.GetFileAsync(filePath, cancellationToken);
                if (bytes is null || bytes.Length == 0)
                {
                    _logger.LogWarning(
                        "Could not read attachment '{FilePath}' for submission {SubmissionId}",
                        filePath,
                        sub.SubmissionId);
                    continue;
                }

                var fileName = Path.GetFileName(filePath);
                if (string.IsNullOrWhiteSpace(fileName))
                {
                    fileName = $"{sub.SubmissionId}{sub.FileExtension}";
                }

                payload.Files.Add(new LoadedAttachmentFile(fileName, bytes));
            }

            result.Add(payload);
        }

        return result;
    }

    private static MultipartFormDataContent BuildMultipartContent(
        PlagiarismCheckMessage message,
        List<SubmissionFilePayload> payloads,
        string? callbackUrl)
    {
        var form = new MultipartFormDataContent();
        var metadataSubmissions = new List<object>();
        var fileIndex = 0;

        foreach (var payload in payloads)
        {
            var fileEntries = new List<object>();

            foreach (var file in payload.Files)
            {
                var fieldName = $"file_{fileIndex++}";
                var fileContent = new ByteArrayContent(file.Content);
                fileContent.Headers.ContentType = new MediaTypeHeaderValue("application/octet-stream");
                form.Add(fileContent, fieldName, file.FileName);

                fileEntries.Add(new
                {
                    fieldName,
                    fileName = file.FileName
                });
            }

            metadataSubmissions.Add(new
            {
                submissionId = payload.SubmissionId,
                studentIdInCourse = payload.StudentIdInCourse,
                fileExtension = payload.FileExtension,
                files = fileEntries
            });
        }

        var metadataObj = new
        {
            assignmentId = message.AssignmentId,
            callbackUrl,
            options = new
            {
                riskThreshold = message.Options.RiskThreshold,
                language = message.Options.Language
            },
            submissions = metadataSubmissions
        };

        var metadataJson = JsonSerializer.Serialize(metadataObj, JsonOptions);
        form.Add(new StringContent(metadataJson, Encoding.UTF8, "application/json"), "metadata");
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
            // Ignore probe errors; main retry loop handles the actual request.
        }
    }

    private static bool IsTransientStatusCode(HttpStatusCode statusCode) =>
        statusCode is HttpStatusCode.BadGateway
            or HttpStatusCode.ServiceUnavailable
            or HttpStatusCode.GatewayTimeout
            or HttpStatusCode.TooManyRequests;

    private static bool IsTransientException(Exception ex, CancellationToken cancellationToken) =>
        ex is HttpRequestException || (ex is TaskCanceledException && !cancellationToken.IsCancellationRequested);

    public void Dispose()
    {
        _httpClient.Dispose();
    }

    private sealed class AsyncPlagiarismAck
    {
        public string? JobId { get; set; }
        public string? Status { get; set; }
    }

    private sealed class SubmissionFilePayload
    {
        public Guid SubmissionId { get; init; }
        public string? StudentIdInCourse { get; init; }
        public string FileExtension { get; init; } = string.Empty;
        public List<LoadedAttachmentFile> Files { get; } = [];
    }

    private sealed record LoadedAttachmentFile(string FileName, byte[] Content);
}
