namespace Greyboard.Application.Abstractions.Notifications.DTOs;

public class RegisterDeviceTokenRequest
{
    public string Token { get; set; } = string.Empty;
    public string Platform { get; set; } = "Android";
    public string? DeviceId { get; set; }
}

public class UnregisterDeviceTokenRequest
{
    public string Token { get; set; } = string.Empty;
}

public record DeviceTokenResponse(
    Guid Id,
    string Platform,
    string? DeviceId,
    bool IsActive,
    DateTime LastUsedAt);

public class PushNotificationPayload
{
    public Guid? NotificationId { get; set; }
    public Guid CourseId { get; set; }
    public string CourseName { get; set; } = string.Empty;
    public string Type { get; set; } = string.Empty;
    public string Title { get; set; } = string.Empty;
    public string Body { get; set; } = string.Empty;
    public Guid? ResourceId { get; set; }
}

public class PushSendResult
{
    public int SentCount { get; set; }
    public int FailedCount { get; set; }
    public List<string> InvalidTokens { get; set; } = [];
}
