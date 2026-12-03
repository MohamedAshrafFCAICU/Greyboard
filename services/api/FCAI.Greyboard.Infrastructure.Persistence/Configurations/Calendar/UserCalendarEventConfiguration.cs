using Greyboard.Domain.Entities.Calendar;
using Greyboard.Infrastructure.Persistence.Configurations;
using Greyboard.Infrastructure.Persistence.Identity;
using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;

namespace FCAI.Greyboard.Infrastructure.Persistence.Configurations.Calendar;

public class UserCalendarEventConfiguration : BaseGuidEntityConfiguration<UserCalendarEvent>
{
    protected override void ConfigureEntity(EntityTypeBuilder<UserCalendarEvent> builder)
    {
        builder.ToTable("UserCalendarEvents");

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

        builder.Property(e => e.Color)
            .HasMaxLength(10);

        #endregion

        #region Relationships

        builder.HasOne<ApplicationUser>()
            .WithMany()
            .HasForeignKey(e => e.UserId)
            .OnDelete(DeleteBehavior.Restrict);

        #endregion

        #region Indexes

        builder.HasIndex(e => e.UserId)
            .HasDatabaseName("IX_UserCalendarEvents_UserId");

        builder.HasIndex(e => new { e.UserId, e.StartDateTime })
            .HasDatabaseName("IX_UserCalendarEvents_UserId_StartDateTime");

        builder.HasIndex(e => e.RecurrenceGroupId)
            .HasDatabaseName("IX_UserCalendarEvents_RecurrenceGroupId")
            .HasFilter("[RecurrenceGroupId] IS NOT NULL");

        #endregion
    }
}
