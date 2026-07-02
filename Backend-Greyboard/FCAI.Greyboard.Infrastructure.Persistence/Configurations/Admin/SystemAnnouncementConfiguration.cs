using Greyboard.Domain.Entities.Admin;
using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;

namespace Greyboard.Infrastructure.Persistence.Configurations.Admin;

public class SystemAnnouncementConfiguration : BaseGuidEntityConfiguration<SystemAnnouncement>
{
    protected override void ConfigureEntity(EntityTypeBuilder<SystemAnnouncement> builder)
    {
        builder.ToTable("SystemAnnouncements");

        builder.Property(e => e.Title)
            .HasMaxLength(500)
            .IsRequired();

        builder.Property(e => e.Content)
            .HasColumnType("nvarchar(max)")
            .IsRequired();

        builder.Property(e => e.Priority)
            .IsRequired()
            .HasConversion<string>()
            .HasMaxLength(32);

        builder.Property(e => e.Status)
            .IsRequired()
            .HasConversion<string>()
            .HasMaxLength(32);

        builder.Property(e => e.TargetRole)
            .HasMaxLength(64);

        // Indexes
        builder.HasIndex(e => e.Status);
        builder.HasIndex(e => e.CreatedByUserId);
        builder.HasIndex(e => e.ExpiresAt);
    }
}
