using Greyboard.Domain.Entities.Admin.Enums;
using Greyboard.Domain.SharedKernel.Base;

namespace Greyboard.Domain.Entities.Admin;

public class AuditLog : Entity<Guid>
{
    protected AuditLog() { }

    public static AuditLog Create(
        Guid performedByUserId,
        string performedByUserName,
        AuditAction action,
        AuditEntityType entityType,
        string? entityId = null,
        string? description = null,
        string? oldValues = null,
        string? newValues = null,
        string? ipAddress = null)
    {
        return new AuditLog
        {
            Id = Guid.NewGuid(),
            PerformedByUserId = performedByUserId,
            PerformedByUserName = performedByUserName,
            Action = action,
            EntityType = entityType,
            EntityId = entityId,
            Description = description,
            OldValues = oldValues,
            NewValues = newValues,
            IpAddress = ipAddress,
            Timestamp = DateTime.UtcNow
        };
    }

    #region Who

    public Guid PerformedByUserId { get; private set; }
    public string PerformedByUserName { get; private set; } = string.Empty;

    #endregion

    #region What

    public AuditAction Action { get; private set; }
    public AuditEntityType EntityType { get; private set; }
    public string? EntityId { get; private set; }
    public string? Description { get; private set; }

    #endregion

    #region Change Data

    public string? OldValues { get; private set; }

    public string? NewValues { get; private set; }

    #endregion

    #region Context

    public string? IpAddress { get; private set; }
    public DateTime Timestamp { get; private set; }

    #endregion
}
