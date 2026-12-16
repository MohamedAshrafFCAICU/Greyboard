using Greyboard.Domain.Entities.Notifications.Enums;
using Greyboard.Domain.SharedKernel.Base;

namespace Greyboard.Domain.Entities.Notifications;

public class UserDeviceToken : Entity<Guid>
{
    protected UserDeviceToken() { }

    public static UserDeviceToken Create(
        Guid userId,
        string token,
        DevicePlatform platform,
        string? deviceId = null)
    {
        return new UserDeviceToken
        {
            Id = Guid.NewGuid(),
            UserId = userId,
            Token = token.Trim(),
            Platform = platform,
            DeviceId = string.IsNullOrWhiteSpace(deviceId) ? null : deviceId.Trim(),
            IsActive = true,
            LastUsedAt = DateTime.UtcNow
        };
    }

    public Guid UserId { get; private set; }
    public string Token { get; private set; } = string.Empty;
    public DevicePlatform Platform { get; private set; }
    public string? DeviceId { get; private set; }
    public bool IsActive { get; private set; } = true;
    public DateTime LastUsedAt { get; private set; }

    public void ReassignOrRefresh(Guid userId, DevicePlatform platform, string? deviceId)
    {
        UserId = userId;
        Platform = platform;
        DeviceId = string.IsNullOrWhiteSpace(deviceId) ? DeviceId : deviceId.Trim();
        IsActive = true;
        LastUsedAt = DateTime.UtcNow;
        IsDeleted = false;
        DeletedOn = null;
        DeletedBy = null;
    }

    public void Deactivate()
    {
        IsActive = false;
        LastUsedAt = DateTime.UtcNow;
    }
}
