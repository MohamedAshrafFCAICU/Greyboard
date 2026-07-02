using Greyboard.Domain.Entities.Notifications;
using Greyboard.Domain.Entities.Notifications.Enums;

namespace Greyboard.Domain.SharedKernel.Interfaces;

public interface INotificationRepository
{
    Task<List<Notification>> GetTopNotificationsAsync(Guid userId, int limit, CancellationToken cancellationToken = default);
    Task<bool> ExistsAsync(NotificationType type, Guid resourceId, Guid courseId, CancellationToken cancellationToken = default);
    Task<bool> ExistsForUserAsync(NotificationType type, Guid resourceId, Guid courseId, Guid userId, CancellationToken cancellationToken = default);
    Task CreateManyAsync(IEnumerable<Notification> notifications, CancellationToken cancellationToken = default);
}
