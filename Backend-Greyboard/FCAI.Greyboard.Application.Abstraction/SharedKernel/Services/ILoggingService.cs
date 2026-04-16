
namespace FCAI.Greyboard.Application.Abstraction.SharedKernel.Services
{
    public interface ILoggingService
    {
        void LogInformation(string message, params object[] args);
        void LogWarning(string message, params object[] args);
        void LogError(string message, params object[] args);
        void LogError(Exception exception, string message, params object[] args);
        void LogDebug(string message, params object[] args);
        void LogCritical(string message, params object[] args);
        void LogCritical(Exception exception, string message, params object[] args);

        /// <summary>
        /// Log with structured properties
        /// </summary>
        void LogWithContext(LogLevel level, string message, Dictionary<string, object> context);

        /// <summary>
        /// Create a scoped logger with additional context
        /// </summary>
        IDisposable BeginScope(Dictionary<string, object> state);

        /// <summary>
        /// Log performance metrics
        /// </summary>
        void LogPerformance(string operation, long elapsedMilliseconds, Dictionary<string, object>? additionalData = null);

        /// <summary>
        /// Log audit event
        /// </summary>
        void LogAudit(string action, string userId, string entityType, string? entityId, Dictionary<string, object>? additionalData = null);

        /// <summary>
        /// Log security event
        /// </summary>
        void LogSecurity(string eventType, string? userId, string ipAddress, bool success, string? reason = null);
    }

    public enum LogLevel
    {
        Trace,
        Debug,
        Information,
        Warning,
        Error,
        Critical
    }
}
