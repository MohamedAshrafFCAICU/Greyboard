// Domain/Entities/UserManagement/Enums/SessionStatus.cs
namespace Greyboard.Domain.Entities.UserManagement.Enums;

/// <summary>
/// Represents the current state of a user session
/// </summary>
public enum SessionStatus
{
    /// <summary>
    /// Session is currently active and valid
    /// </summary>
    Active = 0,

    /// <summary>
    /// Session expired due to token/time expiration
    /// </summary>
    Expired = 1,

    /// <summary>
    /// User explicitly logged out
    /// </summary>
    LoggedOut = 2,

    /// <summary>
    /// Session was forcefully revoked (e.g., by admin or security policy)
    /// </summary>
    Revoked = 3
}
