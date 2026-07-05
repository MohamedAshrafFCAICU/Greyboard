
using Greyboard.Domain.Entities.UserManagement.Enums;
using Greyboard.Domain.SharedKernel.Base;

namespace Greyboard.Domain.Entities.UserManagement;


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

    public Guid UserId { get; set; }



    #endregion

    #region Token


    public string RefreshToken { get; set; } = string.Empty;


    public DateTime ExpiresAt { get; set; }


    public bool IsRememberMe { get; set; }

    #endregion

    #region Device & Browser Info


    public string? DeviceOs { get; set; }

    public string? DeviceType { get; set; }


    public string? BrowserName { get; set; }


    public string? BrowserVersion { get; set; }


    public string? UserAgent { get; set; }

    #endregion

    #region Location & Network


    public string? IpAddress { get; set; }

 
    public string? LocationCountry { get; set; }


    public string? LocationCity { get; set; }

    #endregion

    #region Session Lifecycle


    public SessionStatus SessionStatus { get; set; } = SessionStatus.Active;


    public DateTime? LogoutAt { get; set; }


    public LogoutReason? LogoutReason { get; set; }

    #endregion
}
