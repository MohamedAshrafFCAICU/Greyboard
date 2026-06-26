using Greyboard.Domain.Entities.Calendar;
using Greyboard.Domain.Entities.Calendar.Enums;
using Greyboard.Domain.Entities.CourseManagement;
using Greyboard.Infrastructure.Persistence.Configurations;
using Greyboard.Infrastructure.Persistence.Identity;
using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;

namespace FCAI.Greyboard.Infrastructure.Persistence.Configurations.Calendar;

public class CalendarEventConfiguration : BaseGuidEntityConfiguration<CalendarEvent>
{
    protected override void ConfigureEntity(EntityTypeBuilder<CalendarEvent> builder)
    {
        builder.ToTable("CalendarEvents");

        #region Properties

        builder.Property(e => e.Title)
            .IsRequired()
            .HasMaxLength(256);

        builder.Property(e => e.Description)
            .HasMaxLength(2000);

        builder.Property(e => e.StartDateTime)
            .IsRequired();

        builder.Property(e => e.EndDateTime)
            .IsRequired();

        #endregion

        #region Enum Conversions

        builder.Property(e => e.EventType)
            .HasConversion<string>()
            .HasMaxLength(50)
            .IsRequired();

        builder.Property(e => e.Source)
            .HasConversion<string>()
            .HasMaxLength(50)
            .IsRequired()
            .HasDefaultValue(CalendarEventSource.Manual);

        #endregion

        #region Relationships

        builder.HasOne<Course>()
            .WithMany()
            .HasForeignKey(e => e.CourseId)
            .OnDelete(DeleteBehavior.Restrict);

        builder.HasOne<ApplicationUser>()
            .WithMany()
            .HasForeignKey(e => e.CreatedByUserId)
            .OnDelete(DeleteBehavior.Restrict);

        #endregion

        #region Indexes

        builder.HasIndex(e => e.CourseId)
            .HasDatabaseName("IX_CalendarEvents_CourseId");

        builder.HasIndex(e => new { e.CourseId, e.StartDateTime })
            .HasDatabaseName("IX_CalendarEvents_CourseId_StartDateTime");

        builder.HasIndex(e => e.LinkedEntityId)
            .HasDatabaseName("IX_CalendarEvents_LinkedEntityId")
            .HasFilter("[LinkedEntityId] IS NOT NULL");

        builder.HasIndex(e => e.RecurrenceGroupId)
            .HasDatabaseName("IX_CalendarEvents_RecurrenceGroupId")
            .HasFilter("[RecurrenceGroupId] IS NOT NULL");

        #endregion
    }
}
