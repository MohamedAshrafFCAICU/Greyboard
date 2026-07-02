
using Greyboard.Domain.Entities.UserManagement;
using Microsoft.AspNetCore.Identity;

namespace Greyboard.Infrastructure.Persistence.Identity;


public class ApplicationUser : IdentityUser<Guid>
{
    #region Profile Properties

    public string FirstName { get; set; } = string.Empty;


    public string LastName { get; set; } = string.Empty;


    public string? Title { get; set; }


    public DateOnly? DateOfBirth { get; set; }


    public string? Country { get; set; }

    public string? PictureUrl { get; set; }

    #endregion

    #region Audit

    public DateTime CreatedOn { get; set; }


    public DateTime? LastModifiedOn { get; set; }

    #endregion

    #region Navigation Properties


    public ICollection<UserSession> Sessions { get; set; } = [];

    #endregion
}
