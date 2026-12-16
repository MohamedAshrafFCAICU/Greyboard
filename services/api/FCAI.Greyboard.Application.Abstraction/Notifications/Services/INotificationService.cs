using Greyboard.Application.Abstractions.Notifications.DTOs;
using Greyboard.Domain.Entities.Notifications.Enums;

namespace Greyboard.Application.Abstractions.Notifications.Services;

public interface INotificationService
{
    Task<List<NotificationResponse>> GetTopNotificationsAsync(Guid userId, int limit, CancellationToken cancellationToken = default);
    Task ReadNotificationAsync(Guid userId, Guid notificationId, CancellationToken cancellationToken = default);
    Task ReadAllNotificationsAsync(Guid userId, CancellationToken cancellationToken = default);

    Task<DeviceTokenResponse> RegisterDeviceTokenAsync(Guid userId, RegisterDeviceTokenRequest request, CancellationToken cancellationToken = default);
    Task UnregisterDeviceTokenAsync(Guid userId, string token, CancellationToken cancellationToken = default);
    Task CreateNotificationsForAcceptedStudentsAsync(Guid courseId, NotificationType type, string title, string message, Guid? resourceId = null, CancellationToken cancellationToken = default);
    Task CreateNotificationsForInstructorsAsync(Guid courseId, NotificationType type, string title, string message, Guid? resourceId = null, CancellationToken cancellationToken = default);
    Task CreateNotificationForUserAsync(Guid userId, Guid courseId, NotificationType type, string title, string message, Guid? resourceId = null, CancellationToken cancellationToken = default);
}
