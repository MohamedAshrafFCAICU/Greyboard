namespace Greyboard.Infrastructure.SharedIntegration.Settings;

public class CheatingDetectionServiceSettings
{
    /// <summary>
    /// Integration transport mode: "Http" (for cloud / MonsterASP + Render)
    /// or "RabbitMQ" (for local Docker Compose with shared storage).
    /// </summary>
    public string Mode { get; set; } = "RabbitMQ";

    /// <summary>
    /// Base URL of the ProctEngine Cheating Detection HTTP service (e.g., https://greyboard-proctengine-ai.onrender.com).
    /// </summary>
    public string BaseUrl { get; set; } = string.Empty;

    /// <summary>
    /// When true (and CallbackUrl is set), dispatches jobs asynchronously to POST /api/proctoring/check-async
    /// (202 Accepted) and receives results via POST /api/internal/cheating-detection/callback.
    /// </summary>
    public bool UseAsyncWebhook { get; set; } = true;

    /// <summary>
    /// Public callback URL on this backend that ProctEngine posts results and violation screenshots to
    /// (e.g., https://greyboard.runasp.net/api/internal/cheating-detection/callback).
    /// </summary>
    public string CallbackUrl { get; set; } = string.Empty;

    /// <summary>
    /// Shared secret sent in X-API-Key header on outgoing requests and validated on incoming webhook callbacks.
    /// </summary>
    public string ApiKey { get; set; } = string.Empty;

    /// <summary>
    /// HTTP request timeout in seconds (allows for video upload + Render cold start).
    /// </summary>
    public int TimeoutSeconds { get; set; } = 180;

    /// <summary>
    /// Maximum retry attempts on transient 502/503/504 or timeout while Render wakes up.
    /// </summary>
    public int MaxRetries { get; set; } = 3;
}
