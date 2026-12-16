namespace Greyboard.Domain.Entities.LiveSessions.Enums;

public enum LiveSessionViolationType
{
    ScreenRecorderDetected = 1,
    WatermarkTampered = 2,
    VirtualCameraDetected = 3,
    ScreenCaptureAttempt = 4,
    DevToolsOpened = 5,
    UnauthorizedClient = 6
}
