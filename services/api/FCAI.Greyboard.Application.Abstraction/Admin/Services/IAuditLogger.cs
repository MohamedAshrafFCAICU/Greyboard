using Greyboard.Domain.Entities.Admin.Enums;

namespace Greyboard.Application.Abstractions.Admin.Services;

public interface IAuditLogger
{
    Task RecordAuditLogAsync(Guid performedByUserId, string performedByUserName,
        AuditAction action, AuditEntityType entityType,
        string? entityId = null, string? description = null, string? oldValues = null, string? newValues = null,
        string? ipAddress = null, CancellationToken cancellationToken = default);
}
