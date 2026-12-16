using Greyboard.Domain.Entities.LiveSessions.Enums;
using Greyboard.Domain.SharedKernel.Base;

namespace Greyboard.Domain.Entities.LiveSessions;

public class LiveSessionViolation : Entity<Guid>
{
    protected LiveSessionViolation() { }

    public static LiveSessionViolation Create(
        Guid liveSessionId,
        Guid userId,
        string userFullName,
        string? studentIdInCourse,
        LiveSessionViolationType violationType,
        string details,
        string clientPlatform)
    {
        return new LiveSessionViolation
        {
            Id = Guid.NewGuid(),
            LiveSessionId = liveSessionId,
            UserId = userId,
            UserFullName = userFullName,
            StudentIdInCourse = studentIdInCourse,
            ViolationType = violationType,
            Details = details.Length > 500 ? details[..500] : details,
            ClientPlatform = string.IsNullOrWhiteSpace(clientPlatform) ? "Web" : clientPlatform.Trim(),
            OccurredAt = DateTime.UtcNow
        };
    }

    public Guid LiveSessionId { get; private set; }
    public Guid UserId { get; private set; }
    public string UserFullName { get; private set; } = string.Empty;
    public string? StudentIdInCourse { get; private set; }
    public LiveSessionViolationType ViolationType { get; private set; }
    public string Details { get; private set; } = string.Empty;
    public string ClientPlatform { get; private set; } = "Web";
    public DateTime OccurredAt { get; private set; }

    public LiveSession? LiveSession { get; set; }
}
