// Infrastructure/SharedKernel/Logging/LoggingService.cs
using FCAI.Greyboard.Application.Abstraction.SharedKernel.Services;
using Microsoft.Extensions.Logging;
using ILogLevel = FCAI.Greyboard.Application.Abstraction.SharedKernel.Services.LogLevel;
using MsLogLevel = Microsoft.Extensions.Logging.LogLevel;

namespace Greyboard.Infrastructure.SharedKernel.Logging;

/// <summary>
/// Comprehensive logging service implementation
/// </summary>
public class LoggingService : ILoggingService
{
    private readonly ILogger<LoggingService> _logger;
    private readonly ILoggerFactory _loggerFactory;

    public LoggingService(ILogger<LoggingService> logger, ILoggerFactory loggerFactory)
    {
        _logger = logger;
        _loggerFactory = loggerFactory;
    }

    public void LogInformation(string message, params object[] args)
    {
        _logger.LogInformation(message, args);
    }

    public void LogWarning(string message, params object[] args)
    {
        _logger.LogWarning(message, args);
    }

    public void LogError(string message, params object[] args)
    {
        _logger.LogError(message, args);
    }

    public void LogError(Exception exception, string message, params object[] args)
    {
        _logger.LogError(exception, message, args);
    }

    public void LogDebug(string message, params object[] args)
    {
        _logger.LogDebug(message, args);
    }

    public void LogCritical(string message, params object[] args)
    {
        _logger.LogCritical(message, args);
    }

    public void LogCritical(Exception exception, string message, params object[] args)
    {
        _logger.LogCritical(exception, message, args);
    }

    public void LogWithContext(ILogLevel level, string message, Dictionary<string, object> context)
    {
        using var scope = _logger.BeginScope(context);
        var msLogLevel = MapLogLevel(level);
        _logger.Log(msLogLevel, message);
    }

    public IDisposable BeginScope(Dictionary<string, object> state)
    {
        return _logger.BeginScope(state)!;
    }

    public void LogPerformance(string operation, long elapsedMilliseconds,
        Dictionary<string, object>? additionalData = null)
    {
        var data = additionalData ?? new Dictionary<string, object>();
        data["Operation"] = operation;
        data["ElapsedMs"] = elapsedMilliseconds;
        data["Timestamp"] = DateTime.UtcNow;

        if (elapsedMilliseconds > 5000)
        {
            _logger.LogWarning("Slow operation detected - Operation: {Operation}, ElapsedMs: {ElapsedMs}",
                operation, elapsedMilliseconds);
        }
        else
        {
            _logger.LogInformation("Performance metric - Operation: {Operation}, ElapsedMs: {ElapsedMs}",
                operation, elapsedMilliseconds);
        }
    }

    public void LogAudit(string action, string userId, string entityType, string? entityId,
        Dictionary<string, object>? additionalData = null)
    {
        var auditData = new Dictionary<string, object>
        {
            ["AuditAction"] = action,
            ["UserId"] = userId,
            ["EntityType"] = entityType,
            ["EntityId"] = entityId ?? "N/A",
            ["Timestamp"] = DateTime.UtcNow
        };

        if (additionalData != null)
        {
            foreach (var kvp in additionalData)
            {
                auditData[kvp.Key] = kvp.Value;
            }
        }

        var auditLogger = _loggerFactory.CreateLogger("Audit");
        auditLogger.LogInformation("AUDIT: {Action} by {UserId} on {EntityType} ({EntityId})",
            action, userId, entityType, entityId);
    }

    public void LogSecurity(string eventType, string? userId, string ipAddress, bool success, string? reason = null)
    {
        var securityData = new Dictionary<string, object>
        {
            ["SecurityEventType"] = eventType,
            ["UserId"] = userId ?? "Anonymous",
            ["IpAddress"] = ipAddress,
            ["Success"] = success,
            ["Reason"] = reason ?? "N/A",
            ["Timestamp"] = DateTime.UtcNow
        };

        var securityLogger = _loggerFactory.CreateLogger("Security");

        if (success)
        {
            securityLogger.LogInformation("SECURITY: {EventType} - Success - User: {UserId}, IP: {IpAddress}",
                eventType, userId, ipAddress);
        }
        else
        {
            securityLogger.LogWarning("SECURITY: {EventType} - Failed - User: {UserId}, IP: {IpAddress}, Reason: {Reason}",
                eventType, userId, ipAddress, reason);
        }
    }

    private static MsLogLevel MapLogLevel(ILogLevel level)
    {
        return level switch
        {
            ILogLevel.Trace => MsLogLevel.Trace,
            ILogLevel.Debug => MsLogLevel.Debug,
            ILogLevel.Information => MsLogLevel.Information,
            ILogLevel.Warning => MsLogLevel.Warning,
            ILogLevel.Error => MsLogLevel.Error,
            ILogLevel.Critical => MsLogLevel.Critical,
            _ => MsLogLevel.Information
        };
    }
}