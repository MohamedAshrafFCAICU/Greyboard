using Greyboard.Domain.Entities.Announcement;
using Greyboard.Infrastructure.Persistence.Configurations;
using Greyboard.Infrastructure.Persistence.Identity;
using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;

namespace FCAI.Greyboard.Infrastructure.Persistence.Configurations.Announcement;

public class AnnouncementCommentConfiguration : BaseGuidEntityConfiguration<AnnouncementComment>
{
    protected override void ConfigureEntity(EntityTypeBuilder<AnnouncementComment> builder)
    {
        builder.ToTable("AnnouncementComments");

        #region Properties

        builder.Property(c => c.Content)
            .IsRequired()
            .HasMaxLength(2000);

        builder.Property(c => c.IsPinned)
            .IsRequired();

        builder.Property(c => c.IsEdited)
            .IsRequired();

        #endregion

        #region Relationships

        builder.HasOne<ApplicationUser>()
            .WithMany()
            .HasForeignKey(c => c.UserId)
            .OnDelete(DeleteBehavior.Restrict);

        builder.HasOne(c => c.Announcement)
            .WithMany(a => a.Comments)
            .HasForeignKey(c => c.AnnouncementId)
            .OnDelete(DeleteBehavior.Cascade);

        builder.HasOne(c => c.ParentComment)
            .WithMany(p => p.Replies)
            .HasForeignKey(c => c.ParentCommentId)
            .OnDelete(DeleteBehavior.Restrict);

        #endregion

        #region Indexes

        builder.HasIndex(c => c.AnnouncementId)
            .HasDatabaseName("IX_AnnouncementComments_AnnouncementId");

        builder.HasIndex(c => c.ParentCommentId)
            .HasDatabaseName("IX_AnnouncementComments_ParentCommentId");

        #endregion
    }
}
