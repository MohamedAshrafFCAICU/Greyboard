// Infrastructure.Persistence/Configurations/ApplicationUserConfiguration.cs
using Greyboard.Infrastructure.Persistence.Identity;
using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;

namespace FCAI.Greyboard.Infrastructure.Persistence.Configurations.Identity;

/// <summary>
/// EF Core Fluent API configuration for ApplicationUser.
/// Only configures what Identity doesn't handle by default:
/// custom profile columns and the relationship to UserSession.
/// No custom indexes — Identity already indexes NormalizedUserName and NormalizedEmail.
/// </summary>
public class ApplicationUserConfiguration : IEntityTypeConfiguration<ApplicationUser>
{
    public void Configure(EntityTypeBuilder<ApplicationUser> builder)
    {
        #region Profile Properties

        builder.Property(u => u.FirstName)
            .IsRequired()
            .HasMaxLength(100);

        builder.Property(u => u.LastName)
            .IsRequired()
            .HasMaxLength(100);

        builder.Property(u => u.Title)
            .HasMaxLength(100);

        builder.Property(u => u.Country)
            .HasMaxLength(100);

        builder.Property(u => u.PictureUrl)
            .HasMaxLength(500);

        #endregion

        #region Indexes

        // Add unique index on PhoneNumber (only for non-null values)
        builder.HasIndex(u => u.PhoneNumber)
            .IsUnique()
            .HasFilter("[PhoneNumber] IS NOT NULL");

        #endregion

        #region Audit Properties

        builder.Property(u => u.CreatedOn)
            .IsRequired();

        #endregion

        #region Relationships

        // One-to-Many: User has many Sessions
        builder.HasMany(u => u.Sessions)
            .WithOne()  // No navigation back from UserSession to ApplicationUser (cross-layer boundary)
            .HasForeignKey(s => s.UserId)
            .OnDelete(DeleteBehavior.Cascade);

        #endregion
    }
}
