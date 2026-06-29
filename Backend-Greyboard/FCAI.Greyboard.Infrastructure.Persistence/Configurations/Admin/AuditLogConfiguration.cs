using Greyboard.Domain.Entities.Admin;
using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;

namespace Greyboard.Infrastructure.Persistence.Configurations.Admin;

public class AuditLogConfiguration : BaseGuidEntityConfiguration<AuditLog>
{
    protected override void ConfigureEntity(EntityTypeBuilder<AuditLog> builder)
    {
        builder.ToTable("AuditLogs");

        builder.Property(e => e.PerformedByUserName)
            .HasMaxLength(512)
            .IsRequired();

        builder.Property(e => e.Action)
            .IsRequired()
            .HasConversion<string>()
            .HasMaxLength(64);

        builder.Property(e => e.EntityType)
            .IsRequired()
            .HasConversion<string>()
            .HasMaxLength(64);

        builder.Property(e => e.EntityId)
            .HasMaxLength(256);

        builder.Property(e => e.Description)
            .HasMaxLength(2000);

        builder.Property(e => e.OldValues)
            .HasColumnType("nvarchar(max)");

        builder.Property(e => e.NewValues)
            .HasColumnType("nvarchar(max)");

        builder.Property(e => e.IpAddress)
            .HasMaxLength(128);

        builder.Property(e => e.Timestamp)
            .IsRequired();

        // Indexes for common query patterns
        builder.HasIndex(e => e.PerformedByUserId);
        builder.HasIndex(e => e.Action);
        builder.HasIndex(e => e.EntityType);
        builder.HasIndex(e => e.Timestamp);
        builder.HasIndex(e => new { e.EntityType, e.EntityId });
    }
}
