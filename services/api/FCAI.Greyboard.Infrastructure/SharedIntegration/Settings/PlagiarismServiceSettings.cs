namespace Greyboard.Infrastructure.SharedIntegration.Settings;

public class PlagiarismServiceSettings
{
    /// <summary>
    /// Integration transport mode: "Http" (for cloud / MonsterASP + Hugging Face Spaces)
    /// or "RabbitMQ" (for local Docker Compose with shared storage).
    /// </summary>
    public string Mode { get; set; } = "RabbitMQ";

    /// <summary>
    /// Base URL of the Plagiarism AI HTTP service (e.g., https://your-space.hf.space).
    /// </summary>
    public string BaseUrl { get; set; } = string.Empty;

    /// <summary>
    /// When true (and CallbackUrl is set), dispatches jobs asynchronously to POST /api/plagiarism/check-async
    /// (202 Accepted) and receives results via POST /api/internal/plagiarism/callback.
    /// When false, falls back to synchronous POST /api/plagiarism/check.
    /// </summary>
    public bool UseAsyncWebhook { get; set; } = true;

    /// <summary>
    /// Public callback URL on this backend that the Plagiarism AI service posts results to
    /// (e.g., https://yoursite.runasp.net/api/internal/plagiarism/callback).
    /// </summary>
    public string CallbackUrl { get; set; } = string.Empty;

    /// <summary>
    /// Shared secret sent in the X-API-Key header on outgoing requests and validated on incoming webhook callbacks.
    /// </summary>
    public string ApiKey { get; set; } = string.Empty;

    /// <summary>
    /// HTTP request timeout in seconds (allows for cold starts and synchronous fallback inference).
    /// </summary>
    public int TimeoutSeconds { get; set; } = 300;

    /// <summary>
    /// Maximum number of retry attempts when the remote AI host is waking up (502/503/504/timeout).
    /// </summary>
    public int MaxRetries { get; set; } = 3;

    /// <summary>
    /// Minutes after which a Pending assignment in async webhook mode is considered stale and reset to NotSent for retry.
    /// </summary>
    public int StalePendingMinutes { get; set; } = 20;

    /// <summary>
    /// Default plagiarism risk threshold (0-100 scale) when an assignment has no explicit threshold.
    /// </summary>
    public decimal DefaultRiskThreshold { get; set; } = 50m;
}
