using Greyboard.Domain.Entities.LiveSessions.Enums;
using Greyboard.Domain.SharedKernel.Base;

namespace Greyboard.Domain.Entities.LiveSessions;

public class LiveSession : Entity<Guid>, IAggregateRoot
{
    protected LiveSession() { }

    public static LiveSession Create(
        Guid courseId,
        Guid createdByUserId,
        string title,
        string roomName,
        string? description = null,
        DateTime? scheduledAt = null,
        bool isStrictProtected = false,
        bool enableWatermark = true,
        bool startImmediately = false)
    {
        var utcNow = DateTime.UtcNow;
        return new LiveSession
        {
            Id = Guid.NewGuid(),
            CourseId = courseId,
            CreatedByUserId = createdByUserId,
            Title = title.Trim(),
            Description = string.IsNullOrWhiteSpace(description) ? null : description.Trim(),
            RoomName = roomName,
            Status = startImmediately ? LiveSessionStatus.Live : LiveSessionStatus.Scheduled,
            ScheduledAt = scheduledAt ?? utcNow,
            StartedAt = startImmediately ? utcNow : null,
            IsStrictProtected = isStrictProtected,
            EnableWatermark = enableWatermark,
            AllowStudentRecording = false
        };
    }

    public Guid CourseId { get; private set; }
    public Guid CreatedByUserId { get; private set; }
    public string Title { get; private set; } = string.Empty;
    public string? Description { get; private set; }
    public string RoomName { get; private set; } = string.Empty;
    public LiveSessionStatus Status { get; private set; } = LiveSessionStatus.Scheduled;
    public DateTime? ScheduledAt { get; private set; }
    public DateTime? StartedAt { get; private set; }
    public DateTime? EndedAt { get; private set; }
    public bool IsStrictProtected { get; private set; }
    public bool EnableWatermark { get; private set; } = true;
    public bool AllowStudentRecording { get; private set; }

    public ICollection<LiveSessionViolation> Violations { get; set; } = [];

    public void Start()
    {
        Status = LiveSessionStatus.Live;
        StartedAt ??= DateTime.UtcNow;
        EndedAt = null;
    }

    public void End()
    {
        Status = LiveSessionStatus.Ended;
        EndedAt = DateTime.UtcNow;
    }
}
