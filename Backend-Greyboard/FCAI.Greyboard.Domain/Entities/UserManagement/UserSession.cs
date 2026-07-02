// Domain/Entities/UserManagement/UserSession.cs
using Greyboard.Domain.Entities.UserManagement.Enums;
using Greyboard.Domain.SharedKernel.Base;

namespace Greyboard.Domain.Entities.UserManagement;

/// <summary>
/// Represents an authenticated user session with device/location context.
/// Each login creates a new session; sessions are tracked for security auditing,
/// multi-device management, and refresh token lifecycle.
/// </summary>
public class UserSession : Entity<Guid>
{
    protected UserSession() { }

    public static UserSession Create(
        Guid userId,
        string refreshToken,
        DateTime expiresAt,
        string? ipAddress = null,
        string? userAgent = null,
        string? deviceOs = null,
        string? deviceType = null,
        string? browserName = null,
        string? browserVersion = null)
    {
        return new UserSession
        {
            Id = Guid.NewGuid(),
            UserId = userId,
            RefreshToken = refreshToken,
            ExpiresAt = expiresAt,
            IpAddress = ipAddress,
            UserAgent = userAgent,
            DeviceOs = deviceOs,
            DeviceType = deviceType,
            BrowserName = browserName,
            BrowserVersion = browserVersion,
            SessionStatus = Enums.SessionStatus.Active
        };
    }

    #region Relationship

    /// <summary>
    /// FK to the user who owns this session
    /// </summary>
    public Guid UserId { get; set; }

    // Navigation to ApplicationUser intentionally omitted:
    // ApplicationUser lives in Persistence (inherits IdentityUser),
    // UserSession lives in Domain. Cross-layer nav would violate Onion Architecture.
    // The FK is sufficient; joins are done at the query/service level.

    #endregion

    #region Token

    /// <summary>
    /// Refresh token issued for this session
    /// </summary>
    public string RefreshToken { get; set; } = string.Empty;

    /// <summary>
    /// When the session (and its refresh token) expires
    /// </summary>
    public DateTime ExpiresAt { get; set; }

    /// <summary>
    /// Whether the user opted for extended session duration
    /// </summary>
    public bool IsRememberMe { get; set; }

    #endregion

    #region Device & Browser Info

    /// <summary>
    /// Operating system of the device (e.g., "Windows 11", "iOS 17")
    /// </summary>
    public string? DeviceOs { get; set; }

    /// <summary>
    /// Device category (e.g., "Desktop", "Mobile", "Tablet")
    /// </summary>
    public string? DeviceType { get; set; }

    /// <summary>
    /// Browser name (e.g., "Chrome", "Firefox", "Safari")
    /// </summary>
    public string? BrowserName { get; set; }

    /// <summary>
    /// Browser version string
    /// </summary>
    public string? BrowserVersion { get; set; }

    /// <summary>
    /// Raw User-Agent header value for detailed analysis
    /// </summary>
    public string? UserAgent { get; set; }

    #endregion

    #region Location & Network

    /// <summary>
    /// IP address from which the session was created
    /// </summary>
    public string? IpAddress { get; set; }

    /// <summary>
    /// Geo-resolved country of the client
    /// </summary>
    public string? LocationCountry { get; set; }

    /// <summary>
    /// Geo-resolved city of the client
    /// </summary>
    public string? LocationCity { get; set; }

    #endregion

    #region Session Lifecycle

    /// <summary>
    /// Current status of this session
    /// </summary>
    public SessionStatus SessionStatus { get; set; } = SessionStatus.Active;

    /// <summary>
    /// When the user logged out (null if session is still active or expired without logout)
    /// </summary>
    public DateTime? LogoutAt { get; set; }

    /// <summary>
    /// Why the session was terminated (null if still active)
    /// </summary>
    public LogoutReason? LogoutReason { get; set; }

    #endregion
}
