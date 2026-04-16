// API/Middleware/RequestLoggingMiddleware.cs
using System.Diagnostics;
using System.Text;

namespace Greyboard.API.Middlewares;

/// <summary>
/// Middleware for logging HTTP requests and responses
/// </summary>
public class RequestLoggingMiddleware
{
    private readonly RequestDelegate _next;
    private readonly ILogger<RequestLoggingMiddleware> _logger;
    private readonly IWebHostEnvironment _env;

    // Paths to exclude from detailed logging
    private static readonly string[] ExcludedPaths = ["/health", "/metrics", "/swagger"];

    // Sensitive headers to redact
    private static readonly string[] SensitiveHeaders = ["Authorization", "Cookie", "X-Api-Key"];

    public RequestLoggingMiddleware(
        RequestDelegate next,
        ILogger<RequestLoggingMiddleware> logger,
        IWebHostEnvironment env)
    {
        _next = next;
        _logger = logger;
        _env = env;
    }

    public async Task InvokeAsync(HttpContext context)
    {
        if (ShouldSkipLogging(context.Request.Path))
        {
            await _next(context);
            return;
        }

        var stopwatch = Stopwatch.StartNew();
        var requestId = context.Items["CorrelationId"]?.ToString() ?? Guid.NewGuid().ToString();

        // Log request
        await LogRequest(context, requestId);

        // Capture the original response body stream
        var originalBodyStream = context.Response.Body;
        using var responseBody = new MemoryStream();
        context.Response.Body = responseBody;

        try
        {
            await _next(context);
        }
        finally
        {
            stopwatch.Stop();

            // Log response
            await LogResponse(context, requestId, stopwatch.ElapsedMilliseconds);

            // Copy the response body back to the original stream
            responseBody.Seek(0, SeekOrigin.Begin);
            await responseBody.CopyToAsync(originalBodyStream);
            context.Response.Body = originalBodyStream;
        }
    }

    private async Task LogRequest(HttpContext context, string requestId)
    {
        var request = context.Request;

        var logData = new Dictionary<string, object>
        {
            ["RequestId"] = requestId,
            ["Method"] = request.Method,
            ["Path"] = request.Path.ToString(),
            ["QueryString"] = request.QueryString.ToString(),
            ["ContentType"] = request.ContentType ?? "N/A",
            ["ContentLength"] = request.ContentLength ?? 0,
            ["UserAgent"] = request.Headers.UserAgent.ToString(),
            ["RemoteIP"] = context.Connection.RemoteIpAddress?.ToString() ?? "Unknown",
            ["UserId"] = context.User?.FindFirst("uid")?.Value ?? "Anonymous"
        };

        if (_env.IsDevelopment())
        {
            logData["Headers"] = GetSafeHeaders(request.Headers);
        }

        _logger.LogInformation("HTTP Request Started - {RequestData}", logData);
    }

    private async Task LogResponse(HttpContext context, string requestId, long elapsedMs)
    {
        var logData = new Dictionary<string, object>
        {
            ["RequestId"] = requestId,
            ["StatusCode"] = context.Response.StatusCode,
            ["ElapsedMs"] = elapsedMs,
            ["ContentType"] = context.Response.ContentType ?? "N/A"
        };

        var logLevel = context.Response.StatusCode switch
        {
            >= 500 => Microsoft.Extensions.Logging.LogLevel.Error,
            >= 400 => Microsoft.Extensions.Logging.LogLevel.Warning,
            _ => Microsoft.Extensions.Logging.LogLevel.Information
        };

        _logger.Log(logLevel, "HTTP Request Completed - {ResponseData}", logData);

        // Log slow requests
        if (elapsedMs > 5000)
        {
            _logger.LogWarning("Slow request detected - RequestId: {RequestId}, Path: {Path}, ElapsedMs: {ElapsedMs}",
                requestId, context.Request.Path, elapsedMs);
        }
    }

    private static bool ShouldSkipLogging(PathString path)
    {
        return ExcludedPaths.Any(p => path.StartsWithSegments(p, StringComparison.OrdinalIgnoreCase));
    }

    private static Dictionary<string, string> GetSafeHeaders(IHeaderDictionary headers)
    {
        var safeHeaders = new Dictionary<string, string>();

        foreach (var header in headers)
        {
            var value = SensitiveHeaders.Contains(header.Key, StringComparer.OrdinalIgnoreCase)
                ? "[REDACTED]"
                : header.Value.ToString();

            safeHeaders[header.Key] = value;
        }

        return safeHeaders;
    }
}