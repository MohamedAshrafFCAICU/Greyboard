// Infrastructure.Persistence/Configurations/UserSessionConfiguration.cs
using Greyboard.Domain.Entities.UserManagement;
using Greyboard.Domain.Entities.UserManagement.Enums;
using Greyboard.Infrastructure.Persistence.Configurations;
using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;

namespace FCAI.Greyboard.Infrastructure.Persistence.Configurations.Identity;

/// <summary>
/// EF Core Fluent API configuration for UserSession.
/// Inherits BaseGuidEntityConfiguration to get standard audit/soft-delete config,
/// then adds session-specific column constraints and indexes.
/// </summary>
public class UserSessionConfiguration : BaseGuidEntityConfiguration<UserSession>
{
    protected override void ConfigureEntity(EntityTypeBuilder<UserSession> builder)
    {
        builder.ToTable("UserSessions");

        #region Token Properties

        builder.Property(s => s.RefreshToken)
            .IsRequired()
            .HasMaxLength(512);

        #endregion

        #region Device & Browser Properties

        builder.Property(s => s.DeviceOs)
            .HasMaxLength(100);

        builder.Property(s => s.DeviceType)
            .HasMaxLength(100);

        builder.Property(s => s.BrowserName)
            .HasMaxLength(100);

        builder.Property(s => s.BrowserVersion)
            .HasMaxLength(100);

        builder.Property(s => s.UserAgent)
            .HasMaxLength(512);

        #endregion

        #region Location & Network Properties

        // Max 45 chars for IPv6 (e.g., "xxxx:xxxx:xxxx:xxxx:xxxx:xxxx:xxxx:xxxx")
        builder.Property(s => s.IpAddress)
            .HasMaxLength(45);

        builder.Property(s => s.LocationCountry)
            .HasMaxLength(100);

        builder.Property(s => s.LocationCity)
            .HasMaxLength(100);

        #endregion

        #region Enum Conversions — Stored as string for DB readability

        builder.Property(s => s.SessionStatus)
            .HasConversion<string>()
            .HasMaxLength(50)
            .IsRequired();

        builder.Property(s => s.LogoutReason)
            .HasConversion<string>()
            .HasMaxLength(50);

        #endregion

        #region Indexes — Only where query patterns justify them

        // UserId: High-frequency query "get all sessions for user X"
        // High selectivity (each user has ~1-10 sessions)
        builder.HasIndex(s => s.UserId)
            .HasDatabaseName("IX_UserSessions_UserId");

        // RefreshToken: Hot path — token refresh/validation must be O(1)
        // Unique constraint also prevents token collision
        builder.HasIndex(s => s.RefreshToken)
            .IsUnique()
            .HasDatabaseName("IX_UserSessions_RefreshToken");

        // SessionStatus: NOT indexed — only 4 values (low selectivity),
        // always filtered in combination with UserId which is already indexed.

        // ExpiresAt: NOT indexed — used only in background cleanup jobs,
        // not a critical query path. Can be added later if needed.

        #endregion
    }
}
