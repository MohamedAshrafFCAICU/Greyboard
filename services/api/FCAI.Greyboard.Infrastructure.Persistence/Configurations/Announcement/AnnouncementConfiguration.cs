using Greyboard.Domain.Entities.Announcement;
using Greyboard.Infrastructure.Persistence.Configurations;
using Greyboard.Infrastructure.Persistence.Identity;
using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;
using AnnouncementEntity = Greyboard.Domain.Entities.Announcement.Announcement;

namespace FCAI.Greyboard.Infrastructure.Persistence.Configurations.Announcement;

public class AnnouncementConfiguration : BaseGuidEntityConfiguration<AnnouncementEntity>
{
    protected override void ConfigureEntity(EntityTypeBuilder<AnnouncementEntity> builder)
    {
        builder.ToTable("Announcements");

        #region Properties

        builder.Property(a => a.Title)
            .IsRequired()
            .HasMaxLength(256);

        builder.Property(a => a.Content)
            .IsRequired()
            .HasColumnType("nvarchar(max)");

        builder.Property(a => a.IsPinned)
            .IsRequired();

        builder.Property(a => a.AllowComments)
            .IsRequired();

        builder.Property(a => a.IsEdited)
            .IsRequired();

        #endregion

        #region Relationships

        builder.HasOne<ApplicationUser>()
            .WithMany()
            .HasForeignKey(a => a.CreatedByUserId)
            .OnDelete(DeleteBehavior.Restrict);

        builder.HasMany(a => a.Attachments)
            .WithOne()
            .HasForeignKey(att => att.AnnouncementId)
            .OnDelete(DeleteBehavior.Cascade);

        builder.HasMany(a => a.Comments)
            .WithOne(c => c.Announcement)
            .HasForeignKey(c => c.AnnouncementId)
            .OnDelete(DeleteBehavior.Cascade);

        #endregion

        #region Indexes

        builder.HasIndex(a => a.CourseId)
            .HasDatabaseName("IX_Announcements_CourseId");

        builder.HasIndex(a => new { a.CourseId, a.IsPinned })
            .HasDatabaseName("IX_Announcements_CourseId_IsPinned");

        #endregion
    }
}
