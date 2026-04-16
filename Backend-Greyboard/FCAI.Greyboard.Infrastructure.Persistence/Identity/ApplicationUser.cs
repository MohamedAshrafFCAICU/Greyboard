// Infrastructure.Persistence/Identity/ApplicationUser.cs
using Greyboard.Domain.Entities.UserManagement;
using Microsoft.AspNetCore.Identity;

namespace Greyboard.Infrastructure.Persistence.Identity;

/// <summary>
/// Application user extending ASP.NET Core Identity with profile information.
/// Lives in Persistence (not Domain) because IdentityUser is a framework class —
/// placing it in Domain would force an Identity NuGet dependency on the Domain layer,
/// violating Onion Architecture.
/// </summary>
public class ApplicationUser : IdentityUser<Guid>
{
    #region Profile Properties

    /// <summary>
    /// User's first name
    /// </summary>
    public string FirstName { get; set; } = string.Empty;

    /// <summary>
    /// User's last name
    /// </summary>
    public string LastName { get; set; } = string.Empty;

    /// <summary>
    /// Academic or professional title (e.g., "Dr.", "Prof.", "Eng.")
    /// </summary>
    public string? Title { get; set; }

    /// <summary>
    /// User's date of birth
    /// </summary>
    public DateOnly? DateOfBirth { get; set; }

    /// <summary>
    /// User's country of residence
    /// </summary>
    public string? Country { get; set; }

    public string? PictureUrl { get; set; }

    #endregion

    #region Audit

    /// <summary>
    /// UTC timestamp when the user account was created
    /// </summary>
    public DateTime CreatedOn { get; set; }

    /// <summary>
    /// UTC timestamp when the user profile was last modified
    /// </summary>
    public DateTime? LastModifiedOn { get; set; }

    #endregion

    #region Navigation Properties

    /// <summary>
    /// All login sessions for this user.
    /// Business justification: needed for "view my active sessions",
    /// "revoke all sessions on password change", and security audit queries.
    /// </summary>
    public ICollection<UserSession> Sessions { get; set; } = [];

    #endregion
}
