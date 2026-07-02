using Greyboard.Domain.Entities.Notifications.Enums;
using Greyboard.Domain.SharedKernel.Base;

namespace Greyboard.Domain.Entities.Notifications;

public class Notification : Entity<Guid>
{
    protected Notification() { }

    public static Notification Create(
        Guid userId,
        Guid courseId,
        string courseName,
        NotificationType type,
        string title,
        string message,
        Guid? resourceId = null)
    {
        return new Notification
        {
            Id = Guid.NewGuid(),
            UserId = userId,
            CourseId = courseId,
            CourseName = courseName,
            Type = type,
            Title = title,
            Message = message,
            IsRead = false,
            ResourceId = resourceId
        };
    }

    #region Properties

    public Guid UserId { get; private set; }
    public Guid CourseId { get; private set; }
    public string CourseName { get; private set; } = string.Empty;
    public NotificationType Type { get; private set; }
    public string Title { get; private set; } = string.Empty;
    public string Message { get; private set; } = string.Empty;
    public bool IsRead { get; private set; }
    public Guid? ResourceId { get; private set; }

    #endregion

    #region Domain Behavior

    public void MarkAsRead()
    {
        IsRead = true;
    }

    #endregion
}
