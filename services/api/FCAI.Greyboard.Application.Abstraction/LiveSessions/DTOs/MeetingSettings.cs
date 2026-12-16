namespace Greyboard.Application.Abstractions.LiveSessions.DTOs;

public record MeetingSettings
{
    public string JitsiDomain { get; init; } = "meet.jit.si";
    public string JaasAppId { get; init; } = string.Empty;
    public string JaasKeyId { get; init; } = string.Empty;
    public string JaasPrivateKeyPem { get; init; } = string.Empty;
    public int TokenExpirationMinutes { get; init; } = 180;
}
