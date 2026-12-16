using System.Net;
using System.Net.Http.Headers;
using System.Security.Cryptography;
using System.Text;
using System.Text.Json;
using System.Text.Json.Serialization;
using Greyboard.Application.Abstractions.Notifications.DTOs;
using Greyboard.Application.Abstractions.Notifications.Services;
using Microsoft.Extensions.Logging;
using Microsoft.Extensions.Options;

namespace Greyboard.Infrastructure.Notifications;

/// <summary>
/// Sends Firebase Cloud Messaging (FCM) HTTP v1 push notifications using a Firebase Service Account JSON
/// (Google OAuth2 RS256 JWT assertion). Delivers high-priority Android and APNs alert payloads so notifications
/// wake up and display in the system tray even when the Flutter mobile app is terminated/closed.
/// </summary>
public sealed class FcmPushNotificationService : IPushNotificationService, IDisposable
{
    private const string FcmScope = "https://www.googleapis.com/auth/firebase.messaging";
    private const string DefaultTokenUri = "https://oauth2.googleapis.com/token";
    private const int MaxConcurrency = 10;

    private readonly FirebaseSettings _settings;
    private readonly ILogger<FcmPushNotificationService> _logger;
    private readonly HttpClient _httpClient;
    private readonly SemaphoreSlim _tokenLock = new(1, 1);

    private ServiceAccountCredentials? _credentials;
    private bool _credentialsLoaded;
    private bool _disabledWarningLogged;
    private string? _cachedAccessToken;
    private DateTimeOffset _accessTokenExpiresAt = DateTimeOffset.MinValue;

    public FcmPushNotificationService(
        IOptions<FirebaseSettings> settings,
        ILogger<FcmPushNotificationService> logger,
        IHttpClientFactory? httpClientFactory = null)
    {
        _settings = settings.Value;
        _logger = logger;
        _httpClient = httpClientFactory?.CreateClient("FcmHttpClient") ?? new HttpClient { Timeout = TimeSpan.FromSeconds(15) };
    }

    public async Task<PushSendResult> SendToTokensAsync(
        IReadOnlyCollection<string> deviceTokens,
        PushNotificationPayload payload,
        CancellationToken cancellationToken = default)
    {
        var result = new PushSendResult();

        if (deviceTokens is null || deviceTokens.Count == 0)
            return result;

        if (!_settings.Enabled)
            return result;

        var creds = LoadCredentials();
        if (creds is null)
        {
            if (!_disabledWarningLogged)
            {
                _disabledWarningLogged = true;
                _logger.LogWarning(
                    "FirebaseSettings:Enabled is true, but no valid Firebase Service Account JSON was found. Push notifications are skipped until configured.");
            }
            return result;
        }

        string? accessToken;
        try
        {
            accessToken = await GetAccessTokenAsync(creds, cancellationToken);
        }
        catch (Exception ex)
        {
            _logger.LogError(ex, "Failed to obtain Google OAuth2 access token for FCM HTTP v1.");
            result.FailedCount = deviceTokens.Count;
            return result;
        }

        var projectId = !string.IsNullOrWhiteSpace(_settings.ProjectId)
            ? _settings.ProjectId.Trim()
            : creds.ProjectId;

        var endpoint = $"https://fcm.googleapis.com/v1/projects/{projectId}/messages:send";
        var distinctTokens = deviceTokens
            .Where(t => !string.IsNullOrWhiteSpace(t))
            .Select(t => t.Trim())
            .Distinct()
            .ToList();

        var invalidTokens = new List<string>();
        var invalidLock = new object();
        var sentCount = 0;
        var failedCount = 0;

        using var throttle = new SemaphoreSlim(MaxConcurrency, MaxConcurrency);
        var tasks = distinctTokens.Select(async token =>
        {
            await throttle.WaitAsync(cancellationToken);
            try
            {
                var status = await SendSingleMessageAsync(endpoint, accessToken, token, payload, cancellationToken);
                if (status == SingleSendStatus.Sent)
                {
                    Interlocked.Increment(ref sentCount);
                }
                else
                {
                    Interlocked.Increment(ref failedCount);
                    if (status == SingleSendStatus.InvalidToken)
                    {
                        lock (invalidLock)
                        {
                            invalidTokens.Add(token);
                        }
                    }
                }
            }
            finally
            {
                throttle.Release();
            }
        });

        await Task.WhenAll(tasks);

        result.SentCount = sentCount;
        result.FailedCount = failedCount;
        result.InvalidTokens = invalidTokens;

        if (sentCount > 0 || failedCount > 0)
        {
            _logger.LogInformation(
                "FCM push batch completed for Course={CourseId}, Type={Type}: Sent={Sent}, Failed={Failed}, InvalidTokens={Invalid}",
                payload.CourseId, payload.Type, sentCount, failedCount, invalidTokens.Count);
        }

        return result;
    }

    private async Task<SingleSendStatus> SendSingleMessageAsync(
        string endpoint,
        string accessToken,
        string deviceToken,
        PushNotificationPayload payload,
        CancellationToken cancellationToken)
    {
        var data = new Dictionary<string, string>
        {
            ["courseId"] = payload.CourseId.ToString(),
            ["courseName"] = payload.CourseName ?? string.Empty,
            ["type"] = payload.Type ?? string.Empty,
            ["click_action"] = "FLUTTER_NOTIFICATION_CLICK"
        };

        if (payload.NotificationId.HasValue)
            data["notificationId"] = payload.NotificationId.Value.ToString();

        if (payload.ResourceId.HasValue)
            data["resourceId"] = payload.ResourceId.Value.ToString();

        var channelId = string.IsNullOrWhiteSpace(_settings.AndroidChannelId)
            ? "greyboard_notifications"
            : _settings.AndroidChannelId.Trim();

        // Both top-level "notification" + high-priority Android + APNs alert headers guarantee
        // OS-level delivery and display even when the Flutter app is completely terminated/closed.
        var bodyObj = new
        {
            message = new
            {
                token = deviceToken,
                notification = new
                {
                    title = payload.Title,
                    body = payload.Body
                },
                data,
                android = new
                {
                    priority = "HIGH",
                    notification = new
                    {
                        channel_id = channelId,
                        sound = "default",
                        click_action = "FLUTTER_NOTIFICATION_CLICK"
                    }
                },
                apns = new
                {
                    headers = new Dictionary<string, string>
                    {
                        ["apns-priority"] = "10",
                        ["apns-push-type"] = "alert"
                    },
                    payload = new
                    {
                        aps = new Dictionary<string, object>
                        {
                            ["alert"] = new { title = payload.Title, body = payload.Body },
                            ["sound"] = "default",
                            ["content-available"] = 1
                        }
                    }
                }
            }
        };

        try
        {
            using var request = new HttpRequestMessage(HttpMethod.Post, endpoint);
            request.Headers.Authorization = new AuthenticationHeaderValue("Bearer", accessToken);
            request.Content = new StringContent(JsonSerializer.Serialize(bodyObj), Encoding.UTF8, "application/json");

            using var response = await _httpClient.SendAsync(request, cancellationToken);
            if (response.IsSuccessStatusCode)
                return SingleSendStatus.Sent;

            var errorBody = await response.Content.ReadAsStringAsync(cancellationToken);

            // Detect uninstalled / expired / malformed FCM tokens so caller can deactivate them
            if (response.StatusCode == HttpStatusCode.NotFound ||
                errorBody.Contains("UNREGISTERED", StringComparison.OrdinalIgnoreCase) ||
                errorBody.Contains("registration token is not a valid FCM registration token", StringComparison.OrdinalIgnoreCase))
            {
                _logger.LogInformation("FCM reported unregistered/invalid device token; marking inactive.");
                return SingleSendStatus.InvalidToken;
            }

            _logger.LogWarning("FCM HTTP v1 send failed ({StatusCode}): {Error}", (int)response.StatusCode, errorBody);
            return SingleSendStatus.TransientFailure;
        }
        catch (Exception ex) when (ex is not OperationCanceledException)
        {
            _logger.LogWarning(ex, "Exception sending FCM push notification.");
            return SingleSendStatus.TransientFailure;
        }
    }

    private async Task<string> GetAccessTokenAsync(ServiceAccountCredentials creds, CancellationToken cancellationToken)
    {
        if (!string.IsNullOrEmpty(_cachedAccessToken) && DateTimeOffset.UtcNow < _accessTokenExpiresAt)
            return _cachedAccessToken;

        await _tokenLock.WaitAsync(cancellationToken);
        try
        {
            if (!string.IsNullOrEmpty(_cachedAccessToken) && DateTimeOffset.UtcNow < _accessTokenExpiresAt)
                return _cachedAccessToken;

            var tokenUri = string.IsNullOrWhiteSpace(creds.TokenUri) ? DefaultTokenUri : creds.TokenUri;
            var assertion = CreateSignedJwtAssertion(creds.ClientEmail, creds.PrivateKey, tokenUri);

            using var content = new FormUrlEncodedContent(new Dictionary<string, string>
            {
                ["grant_type"] = "urn:ietf:params:oauth:grant-type:jwt-bearer",
                ["assertion"] = assertion
            });

            using var response = await _httpClient.PostAsync(tokenUri, content, cancellationToken);
            var responseBody = await response.Content.ReadAsStringAsync(cancellationToken);

            if (!response.IsSuccessStatusCode)
                throw new InvalidOperationException($"Google OAuth2 token exchange failed ({(int)response.StatusCode}): {responseBody}");

            using var doc = JsonDocument.Parse(responseBody);
            var token = doc.RootElement.GetProperty("access_token").GetString()
                ?? throw new InvalidOperationException("Google OAuth2 response did not contain access_token.");
            var expiresIn = doc.RootElement.TryGetProperty("expires_in", out var expEl) ? expEl.GetInt32() : 3600;

            _cachedAccessToken = token;
            _accessTokenExpiresAt = DateTimeOffset.UtcNow.AddSeconds(Math.Max(60, expiresIn - 300));

            return token;
        }
        finally
        {
            _tokenLock.Release();
        }
    }

    private static string CreateSignedJwtAssertion(string clientEmail, string privateKeyPem, string tokenUri)
    {
        var now = DateTimeOffset.UtcNow.ToUnixTimeSeconds();
        var headerJson = JsonSerializer.Serialize(new { alg = "RS256", typ = "JWT" });
        var payloadJson = JsonSerializer.Serialize(new
        {
            iss = clientEmail,
            scope = FcmScope,
            aud = tokenUri,
            iat = now,
            exp = now + 3300
        });

        var encodedHeader = Base64UrlEncode(Encoding.UTF8.GetBytes(headerJson));
        var encodedPayload = Base64UrlEncode(Encoding.UTF8.GetBytes(payloadJson));
        var signingInput = $"{encodedHeader}.{encodedPayload}";

        var normalizedPem = privateKeyPem.Replace("\\n", "\n").Trim();
        using var rsa = RSA.Create();
        rsa.ImportFromPem(normalizedPem);

        var signature = rsa.SignData(
            Encoding.UTF8.GetBytes(signingInput),
            HashAlgorithmName.SHA256,
            RSASignaturePadding.Pkcs1);

        return $"{signingInput}.{Base64UrlEncode(signature)}";
    }

    private static string Base64UrlEncode(byte[] bytes)
        => Convert.ToBase64String(bytes).TrimEnd('=').Replace('+', '-').Replace('/', '_');

    private ServiceAccountCredentials? LoadCredentials()
    {
        if (_credentialsLoaded)
            return _credentials;

        _credentialsLoaded = true;

        try
        {
            string? rawJson = null;

            if (!string.IsNullOrWhiteSpace(_settings.ServiceAccountJson))
            {
                var trimmed = _settings.ServiceAccountJson.Trim();
                rawJson = trimmed.StartsWith('{')
                    ? trimmed
                    : Encoding.UTF8.GetString(Convert.FromBase64String(trimmed));
            }
            else if (!string.IsNullOrWhiteSpace(_settings.ServiceAccountJsonPath))
            {
                var path = Path.IsPathRooted(_settings.ServiceAccountJsonPath)
                    ? _settings.ServiceAccountJsonPath
                    : Path.Combine(AppContext.BaseDirectory, _settings.ServiceAccountJsonPath);

                if (File.Exists(path))
                    rawJson = File.ReadAllText(path);
                else
                    _logger.LogWarning("Firebase Service Account JSON file not found at {Path}.", path);
            }

            if (string.IsNullOrWhiteSpace(rawJson))
                return null;

            var parsed = JsonSerializer.Deserialize<ServiceAccountCredentials>(rawJson);
            if (parsed is null ||
                string.IsNullOrWhiteSpace(parsed.ProjectId) ||
                string.IsNullOrWhiteSpace(parsed.ClientEmail) ||
                string.IsNullOrWhiteSpace(parsed.PrivateKey))
            {
                _logger.LogError("Firebase Service Account JSON is missing required fields (project_id, client_email, private_key).");
                return null;
            }

            _credentials = parsed;
            return _credentials;
        }
        catch (Exception ex)
        {
            _logger.LogError(ex, "Failed to load Firebase Service Account credentials.");
            return null;
        }
    }

    public void Dispose()
    {
        _tokenLock.Dispose();
    }

    private enum SingleSendStatus
    {
        Sent,
        InvalidToken,
        TransientFailure
    }

    private sealed class ServiceAccountCredentials
    {
        [JsonPropertyName("project_id")]
        public string ProjectId { get; set; } = string.Empty;

        [JsonPropertyName("client_email")]
        public string ClientEmail { get; set; } = string.Empty;

        [JsonPropertyName("private_key")]
        public string PrivateKey { get; set; } = string.Empty;

        [JsonPropertyName("token_uri")]
        public string? TokenUri { get; set; }
    }
}
