using Greyboard.Domain.Entities.Admin.Enums;

namespace Greyboard.Application.Abstractions.Admin.DTOs;

// ─── Audit Logs ─────────────────────────────────────────────────

public class AuditLogResponse
{
    public Guid Id { get; set; }
    public Guid PerformedByUserId { get; set; }
    public string PerformedByUserName { get; set; } = string.Empty;
    public string Action { get; set; } = string.Empty;
    public string EntityType { get; set; } = string.Empty;
    public string? EntityId { get; set; }
    public string? Description { get; set; }
    public string? OldValues { get; set; }
    public string? NewValues { get; set; }
    public string? IpAddress { get; set; }
    public DateTime Timestamp { get; set; }
}

public class AuditLogListRequest
{
    public Guid? UserId { get; set; }
    public AuditAction? Action { get; set; }
    public AuditEntityType? EntityType { get; set; }
    public DateTime? FromDate { get; set; }
    public DateTime? ToDate { get; set; }
    public string? Search { get; set; }
    public int PageIndex { get; set; } = 1;
    public int PageSize { get; set; } = 50;
}
