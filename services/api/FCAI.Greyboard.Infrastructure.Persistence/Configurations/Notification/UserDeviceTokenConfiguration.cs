using Greyboard.Domain.Entities.Notifications;
using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;

namespace Greyboard.Infrastructure.Persistence.Configurations.Notification;

public class UserDeviceTokenConfiguration : BaseGuidEntityConfiguration<UserDeviceToken>
{
    protected override void ConfigureEntity(EntityTypeBuilder<UserDeviceToken> builder)
    {
        builder.ToTable("UserDeviceTokens");

        builder.Property(t => t.Token)
            .IsRequired()
            .HasMaxLength(512);

        builder.Property(t => t.Platform)
            .IsRequired()
            .HasConversion<string>()
            .HasMaxLength(32);

        builder.Property(t => t.DeviceId)
            .HasMaxLength(256);

        builder.Property(t => t.IsActive)
            .IsRequired()
            .HasDefaultValue(true);

        builder.Property(t => t.LastUsedAt)
            .IsRequired();

        builder.HasIndex(t => t.Token)
            .IsUnique()
            .HasDatabaseName("IX_UserDeviceTokens_Token");

        builder.HasIndex(t => new { t.UserId, t.IsActive })
            .HasDatabaseName("IX_UserDeviceTokens_UserId_IsActive");
    }
}
