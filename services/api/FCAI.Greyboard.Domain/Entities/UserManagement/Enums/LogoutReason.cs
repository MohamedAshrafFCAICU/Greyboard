// Domain/Entities/UserManagement/Enums/LogoutReason.cs
namespace Greyboard.Domain.Entities.UserManagement.Enums;

/// <summary>
/// Describes why a session was terminated
/// </summary>
public enum LogoutReason
{
    /// <summary>
    /// User clicked logout voluntarily
    /// </summary>
    UserInitiated = 0,

    /// <summary>
    /// Session expired due to token lifetime
    /// </summary>
    TokenExpired = 1,

    /// <summary>
    /// Session was explicitly revoked (e.g., "logout all devices")
    /// </summary>
    SessionRevoked = 2,

    /// <summary>
    /// User changed password, invalidating existing sessions
    /// </summary>
    PasswordChanged = 3,

    /// <summary>
    /// Account was locked due to security policy
    /// </summary>
    AccountLocked = 4,

    /// <summary>
    /// An administrator forcefully ended the session
    /// </summary>
    AdminForced = 5
}
