
namespace FCAI.Greyboard.Application.Abstraction.SharedKernel.Services
{
    /// <summary>
    /// Notification service abstraction for multi-channel notifications
    /// </summary>
    public interface INotificationService
    {
        /// <summary>
        /// Sends notification through specified channel
        /// </summary>
        Task<NotificationResult> SendAsync(Notification notification, CancellationToken cancellationToken = default);

        /// <summary>
        /// Sends notification to multiple recipients
        /// </summary>
        Task<IEnumerable<NotificationResult>> SendBulkAsync(BulkNotification notification,
            CancellationToken cancellationToken = default);

        /// <summary>
        /// Sends notification through multiple channels
        /// </summary>
        Task<IEnumerable<NotificationResult>> SendMultiChannelAsync(MultiChannelNotification notification,
            CancellationToken cancellationToken = default);

        /// <summary>
        /// Schedules a notification for future delivery
        /// </summary>
        Task<string> ScheduleAsync(Notification notification, DateTime scheduledTime,
            CancellationToken cancellationToken = default);

        /// <summary>
        /// Cancels a scheduled notification
        /// </summary>
        Task<bool> CancelScheduledAsync(string notificationId, CancellationToken cancellationToken = default);

        /// <summary>
        /// Gets user's notifications
        /// </summary>
        Task<IEnumerable<NotificationRecord>> GetUserNotificationsAsync(string userId,
            int pageIndex = 1, int pageSize = 20, CancellationToken cancellationToken = default);

        /// <summary>
        /// Marks notification as read
        /// </summary>
        Task<bool> MarkAsReadAsync(string notificationId, CancellationToken cancellationToken = default);

        /// <summary>
        /// Marks all notifications as read for a user
        /// </summary>
        Task<int> MarkAllAsReadAsync(string userId, CancellationToken cancellationToken = default);

        /// <summary>
        /// Gets unread notification count
        /// </summary>
        Task<int> GetUnreadCountAsync(string userId, CancellationToken cancellationToken = default);
    }

    /// <summary>
    /// Base notification model
    /// </summary>
    public class Notification
    {
        public string RecipientId { get; set; } = string.Empty;
        public string? RecipientEmail { get; set; }
        public string Title { get; set; } = string.Empty;
        public string Body { get; set; } = string.Empty;
        public NotificationChannel Channel { get; set; } = NotificationChannel.InApp;
        public NotificationType Type { get; set; } = NotificationType.Information;
        public NotificationPriority Priority { get; set; } = NotificationPriority.Normal;
        public Dictionary<string, object>? Data { get; set; }
        public string? ActionUrl { get; set; }
        public string? ImageUrl { get; set; }
        public DateTime? ExpiresAt { get; set; }
    }

    /// <summary>
    /// Bulk notification for multiple recipients
    /// </summary>
    public class BulkNotification
    {
        public IEnumerable<string> RecipientIds { get; set; } = [];
        public string Title { get; set; } = string.Empty;
        public string Body { get; set; } = string.Empty;
        public NotificationChannel Channel { get; set; } = NotificationChannel.InApp;
        public NotificationType Type { get; set; } = NotificationType.Information;
        public Dictionary<string, object>? Data { get; set; }
    }

    /// <summary>
    /// Multi-channel notification
    /// </summary>
    public class MultiChannelNotification : Notification
    {
        public IEnumerable<NotificationChannel> Channels { get; set; } = [NotificationChannel.InApp];
    }

    /// <summary>
    /// Notification record for storage/retrieval
    /// </summary>
    public class NotificationRecord
    {
        public string Id { get; set; } = string.Empty;
        public string RecipientId { get; set; } = string.Empty;
        public string Title { get; set; } = string.Empty;
        public string Body { get; set; } = string.Empty;
        public NotificationType Type { get; set; }
        public bool IsRead { get; set; }
        public DateTime CreatedAt { get; set; }
        public DateTime? ReadAt { get; set; }
        public string? ActionUrl { get; set; }
        public Dictionary<string, object>? Data { get; set; }
    }

    /// <summary>
    /// Notification result
    /// </summary>
    public class NotificationResult
    {
        public bool Success { get; set; }
        public string? NotificationId { get; set; }
        public string? RecipientId { get; set; }
        public NotificationChannel Channel { get; set; }
        public string? ErrorMessage { get; set; }

        public static NotificationResult SuccessResult(string notificationId, string recipientId, NotificationChannel channel)
            => new() { Success = true, NotificationId = notificationId, RecipientId = recipientId, Channel = channel };

        public static NotificationResult FailureResult(string recipientId, NotificationChannel channel, string error)
            => new() { Success = false, RecipientId = recipientId, Channel = channel, ErrorMessage = error };
    }

    public enum NotificationChannel
    {
        InApp,
        Email,
        Push,
        Sms,
        WebSocket
    }

    public enum NotificationType
    {
        Information,
        Success,
        Warning,
        Error,
        Reminder,
        Assignment,
        Grade,
        Announcement,
        Message,
        System
    }

    public enum NotificationPriority
    {
        Low,
        Normal,
        High,
        Urgent
    }
}
