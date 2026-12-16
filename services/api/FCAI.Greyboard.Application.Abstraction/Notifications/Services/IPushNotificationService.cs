using Greyboard.Application.Abstractions.Notifications.DTOs;

namespace Greyboard.Application.Abstractions.Notifications.Services;

public interface IPushNotificationService
{
    Task<PushSendResult> SendToTokensAsync(
        IReadOnlyCollection<string> deviceTokens,
        PushNotificationPayload payload,
        CancellationToken cancellationToken = default);
}
