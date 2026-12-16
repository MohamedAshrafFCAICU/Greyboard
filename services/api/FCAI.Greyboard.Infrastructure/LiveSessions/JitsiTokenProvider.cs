using System.Security.Cryptography;
using System.Text;
using System.Text.Json;
using Greyboard.Application.Abstractions.LiveSessions.DTOs;
using Greyboard.Application.Abstractions.LiveSessions.Services;
using Microsoft.Extensions.Logging;
using Microsoft.Extensions.Options;

namespace Greyboard.Infrastructure.LiveSessions;

public class JitsiTokenProvider : IJitsiTokenProvider
{
    private readonly MeetingSettings _settings;
    private readonly ILogger<JitsiTokenProvider> _logger;

    public JitsiTokenProvider(
        IOptions<MeetingSettings> settings,
        ILogger<JitsiTokenProvider> logger)
    {
        _settings = settings.Value;
        _logger = logger;
    }

    public string GetJitsiDomain()
    {
        if (!string.IsNullOrWhiteSpace(_settings.JaasAppId))
            return string.IsNullOrWhiteSpace(_settings.JitsiDomain) ? "8x8.vc" : _settings.JitsiDomain.Trim();

        return string.IsNullOrWhiteSpace(_settings.JitsiDomain) ? "meet.jit.si" : _settings.JitsiDomain.Trim();
    }

    public string FormatRoomName(string rawRoomName)
    {
        if (!string.IsNullOrWhiteSpace(_settings.JaasAppId))
            return $"{_settings.JaasAppId.Trim().TrimEnd('/')}/{rawRoomName}";

        return rawRoomName;
    }

    public string? GenerateJwtIfConfigured(
        Guid userId,
        string displayName,
        string email,
        string rawRoomName,
        bool isModerator,
        bool allowRecording)
    {
        if (string.IsNullOrWhiteSpace(_settings.JaasAppId) ||
            string.IsNullOrWhiteSpace(_settings.JaasKeyId) ||
            string.IsNullOrWhiteSpace(_settings.JaasPrivateKeyPem))
        {
            return null;
        }

        try
        {
            var now = DateTimeOffset.UtcNow;
            var exp = now.AddMinutes(Math.Max(15, _settings.TokenExpirationMinutes));

            var header = new Dictionary<string, object>
            {
                ["alg"] = "RS256",
                ["kid"] = _settings.JaasKeyId.Trim(),
                ["typ"] = "JWT"
            };

            var payload = new Dictionary<string, object>
            {
                ["aud"] = "jitsi",
                ["iss"] = "chat",
                ["sub"] = _settings.JaasAppId.Trim(),
                ["room"] = rawRoomName,
                ["nbf"] = now.AddSeconds(-10).ToUnixTimeSeconds(),
                ["exp"] = exp.ToUnixTimeSeconds(),
                ["context"] = new Dictionary<string, object>
                {
                    ["user"] = new Dictionary<string, object>
                    {
                        ["id"] = userId.ToString(),
                        ["name"] = displayName,
                        ["email"] = email,
                        ["moderator"] = isModerator ? "true" : "false"
                    },
                    ["features"] = new Dictionary<string, object>
                    {
                        ["livestreaming"] = isModerator ? "true" : "false",
                        ["recording"] = (isModerator || allowRecording) ? "true" : "false",
                        ["outbound-call"] = "false",
                        ["transcription"] = isModerator ? "true" : "false"
                    }
                }
            };

            var encodedHeader = Base64UrlEncode(JsonSerializer.SerializeToUtf8Bytes(header));
            var encodedPayload = Base64UrlEncode(JsonSerializer.SerializeToUtf8Bytes(payload));
            var signingInput = Encoding.ASCII.GetBytes($"{encodedHeader}.{encodedPayload}");

            using var rsa = RSA.Create();
            rsa.ImportFromPem(_settings.JaasPrivateKeyPem.Replace("\\n", "\n"));
            var signature = rsa.SignData(signingInput, HashAlgorithmName.SHA256, RSASignaturePadding.Pkcs1);
            var encodedSignature = Base64UrlEncode(signature);

            return $"{encodedHeader}.{encodedPayload}.{encodedSignature}";
        }
        catch (Exception ex)
        {
            _logger.LogError(ex, "Failed to generate JaaS JWT token; falling back to unauthenticated Jitsi room.");
            return null;
        }
    }

    private static string Base64UrlEncode(byte[] bytes)
    {
        return Convert.ToBase64String(bytes)
            .TrimEnd('=')
            .Replace('+', '-')
            .Replace('/', '_');
    }
}
