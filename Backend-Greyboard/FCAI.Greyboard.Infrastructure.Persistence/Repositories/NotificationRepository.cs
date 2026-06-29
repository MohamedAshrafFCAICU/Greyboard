using Greyboard.Domain.Entities.Notifications;
using Greyboard.Domain.Entities.Notifications.Enums;
using Greyboard.Domain.SharedKernel.Interfaces;
using Greyboard.Infrastructure.Persistence.Context;
using Microsoft.EntityFrameworkCore;

namespace Greyboard.Infrastructure.Persistence.Repositories;

public class NotificationRepository : INotificationRepository
{
    private readonly ApplicationDbContext _context;

    public NotificationRepository(ApplicationDbContext context)
    {
        _context = context;
    }

    public async Task<List<Notification>> GetTopNotificationsAsync(Guid userId, int limit, CancellationToken cancellationToken = default)
    {
        return await _context.Notifications
            .AsNoTracking()
            .Where(n => n.UserId == userId && !n.IsDeleted)
            .OrderByDescending(n => n.CreatedOn)
            .Take(limit)
            .ToListAsync(cancellationToken);
    }

    public async Task<bool> ExistsAsync(NotificationType type, Guid resourceId, Guid courseId, CancellationToken cancellationToken = default)
    {
        return await _context.Notifications
            .AsNoTracking()
            .AnyAsync(n => n.Type == type && n.ResourceId == resourceId && n.CourseId == courseId && !n.IsDeleted, cancellationToken);
    }

    public async Task<bool> ExistsForUserAsync(NotificationType type, Guid resourceId, Guid courseId, Guid userId, CancellationToken cancellationToken = default)
    {
        return await _context.Notifications
            .AsNoTracking()
            .AnyAsync(n => n.Type == type && n.ResourceId == resourceId && n.CourseId == courseId && n.UserId == userId && !n.IsDeleted, cancellationToken);
    }

    public async Task CreateManyAsync(IEnumerable<Notification> notifications, CancellationToken cancellationToken = default)
    {
        await _context.Notifications.AddRangeAsync(notifications, cancellationToken);
    }
}
