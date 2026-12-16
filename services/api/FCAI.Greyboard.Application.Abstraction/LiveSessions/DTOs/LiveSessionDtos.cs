namespace Greyboard.Application.Abstractions.LiveSessions.DTOs;

public record CreateLiveSessionRequest
{
    public string Title { get; init; } = string.Empty;
    public string? Description { get; init; }
    public DateTime? ScheduledAt { get; init; }
    public bool StartImmediately { get; init; } = true;
    public bool IsStrictProtected { get; init; } = false;
    public bool EnableWatermark { get; init; } = true;
}

public record JoinLiveSessionRequest
{
    public string ClientPlatform { get; init; } = "Web";
}

public record ReportLiveSessionViolationRequest
{
    public string ViolationType { get; init; } = string.Empty;
    public string Details { get; init; } = string.Empty;
    public string ClientPlatform { get; init; } = "Web";
}

public record LiveSessionResponse
{
    public Guid Id { get; init; }
    public Guid CourseId { get; init; }
    public string Title { get; init; } = string.Empty;
    public string? Description { get; init; }
    public string RoomName { get; init; } = string.Empty;
    public string Status { get; init; } = string.Empty;
    public DateTime? ScheduledAt { get; init; }
    public DateTime? StartedAt { get; init; }
    public DateTime? EndedAt { get; init; }
    public bool IsStrictProtected { get; init; }
    public bool EnableWatermark { get; init; }
    public bool AllowStudentRecording { get; init; }
    public int ViolationCount { get; init; }
    public DateTime CreatedOn { get; init; }
}

public record JoinLiveSessionResponse
{
    public Guid SessionId { get; init; }
    public string Title { get; init; } = string.Empty;
    public string JitsiDomain { get; init; } = string.Empty;
    public string RoomName { get; init; } = string.Empty;
    public string? Jwt { get; init; }
    public bool IsModerator { get; init; }
    public string DisplayName { get; init; } = string.Empty;
    public string Email { get; init; } = string.Empty;
    public string? StudentIdInCourse { get; init; }
    public bool IsStrictProtected { get; init; }
    public bool EnableWatermark { get; init; }
    public bool AllowStudentRecording { get; init; }
    public string WatermarkText { get; init; } = string.Empty;
}

public record LiveSessionViolationResponse
{
    public Guid Id { get; init; }
    public Guid LiveSessionId { get; init; }
    public Guid UserId { get; init; }
    public string UserFullName { get; init; } = string.Empty;
    public string? StudentIdInCourse { get; init; }
    public string ViolationType { get; init; } = string.Empty;
    public string Details { get; init; } = string.Empty;
    public string ClientPlatform { get; init; } = string.Empty;
    public DateTime OccurredAt { get; init; }
}
