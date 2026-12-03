namespace Greyboard.Application.Abstractions.Notifications.DTOs;

public record NotificationResponse(
    Guid Id,
    Guid UserId,
    Guid CourseId,
    string CourseName,
    string Type,
    string Title,
    string Message,
    bool IsRead,
    Guid? ResourceId,
    DateTime CreatedOn
);
