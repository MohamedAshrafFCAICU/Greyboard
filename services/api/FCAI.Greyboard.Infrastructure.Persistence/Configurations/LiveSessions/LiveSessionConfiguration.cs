using Greyboard.Domain.Entities.LiveSessions;
using Greyboard.Domain.Entities.LiveSessions.Enums;
using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;

namespace FCAI.Greyboard.Infrastructure.Persistence.Configurations.LiveSessions;

public class LiveSessionConfiguration : IEntityTypeConfiguration<LiveSession>
{
    public void Configure(EntityTypeBuilder<LiveSession> builder)
    {
        builder.ToTable("LiveSessions");

        builder.HasKey(s => s.Id);

        builder.Property(s => s.CourseId).IsRequired();
        builder.Property(s => s.CreatedByUserId).IsRequired();

        builder.Property(s => s.Title)
            .IsRequired()
            .HasMaxLength(200);

        builder.Property(s => s.Description)
            .HasMaxLength(1000);

        builder.Property(s => s.RoomName)
            .IsRequired()
            .HasMaxLength(128);

        builder.Property(s => s.Status)
            .IsRequired()
            .HasDefaultValue(LiveSessionStatus.Scheduled);

        builder.Property(s => s.IsStrictProtected)
            .IsRequired()
            .HasDefaultValue(false);

        builder.Property(s => s.EnableWatermark)
            .IsRequired()
            .HasDefaultValue(true);

        builder.Property(s => s.AllowStudentRecording)
            .IsRequired()
            .HasDefaultValue(false);

        builder.HasIndex(s => s.CourseId);
        builder.HasIndex(s => s.RoomName).IsUnique();
        builder.HasIndex(s => new { s.CourseId, s.Status });

        builder.HasMany(s => s.Violations)
            .WithOne(v => v.LiveSession)
            .HasForeignKey(v => v.LiveSessionId)
            .OnDelete(DeleteBehavior.Cascade);
    }
}
