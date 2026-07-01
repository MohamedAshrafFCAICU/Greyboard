using Greyboard.Domain.Entities.Admin.Enums;
using Greyboard.Domain.SharedKernel.Base;

namespace Greyboard.Domain.Entities.Admin;

/// <summary>
/// Records admin and system activity for monitoring and auditing purposes.
/// Stored in a dedicated DB table for querying by admins.
/// </summary>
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

    /// <summary>
    /// JSON-serialized previous state (for update/delete operations)
    /// </summary>
    public string? OldValues { get; private set; }

    /// <summary>
    /// JSON-serialized new state (for create/update operations)
    /// </summary>
    public string? NewValues { get; private set; }

    #endregion

    #region Context

    public string? IpAddress { get; private set; }
    public DateTime Timestamp { get; private set; }

    #endregion
}
