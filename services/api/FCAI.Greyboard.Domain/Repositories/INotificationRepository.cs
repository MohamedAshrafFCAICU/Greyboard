using Greyboard.Domain.Entities.Notifications;
using Greyboard.Domain.Entities.Notifications.Enums;

namespace FCAI.Greyboard.Domain.Repositories;

public interface INotificationRepository
{
    Task<List<Notification>> GetTopNotificationsAsync(Guid userId, int limit, CancellationToken cancellationToken = default);
    Task<bool> ExistsAsync(NotificationType type, Guid resourceId, Guid courseId, CancellationToken cancellationToken = default);
    Task<bool> ExistsForUserAsync(NotificationType type, Guid resourceId, Guid courseId, Guid userId, CancellationToken cancellationToken = default);
    Task CreateManyAsync(IEnumerable<Notification> notifications, CancellationToken cancellationToken = default);
    Task MarkAllAsReadAsync(Guid userId, CancellationToken cancellationToken = default);
}
