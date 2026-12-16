using Greyboard.Domain.Entities.LiveSessions;
using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;

namespace FCAI.Greyboard.Infrastructure.Persistence.Configurations.LiveSessions;

public class LiveSessionViolationConfiguration : IEntityTypeConfiguration<LiveSessionViolation>
{
    public void Configure(EntityTypeBuilder<LiveSessionViolation> builder)
    {
        builder.ToTable("LiveSessionViolations");

        builder.HasKey(v => v.Id);

        builder.Property(v => v.LiveSessionId).IsRequired();
        builder.Property(v => v.UserId).IsRequired();

        builder.Property(v => v.UserFullName)
            .IsRequired()
            .HasMaxLength(200);

        builder.Property(v => v.StudentIdInCourse)
            .HasMaxLength(64);

        builder.Property(v => v.ViolationType).IsRequired();

        builder.Property(v => v.Details)
            .IsRequired()
            .HasMaxLength(500);

        builder.Property(v => v.ClientPlatform)
            .IsRequired()
            .HasMaxLength(64);

        builder.Property(v => v.OccurredAt).IsRequired();

        builder.HasIndex(v => v.LiveSessionId);
        builder.HasIndex(v => new { v.LiveSessionId, v.OccurredAt });
    }
}
