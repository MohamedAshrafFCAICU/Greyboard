using Greyboard.Domain.Entities.Announcement;
using Greyboard.Infrastructure.Persistence.Configurations;
using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;

namespace FCAI.Greyboard.Infrastructure.Persistence.Configurations.Announcement;

public class AnnouncementAttachmentConfiguration : BaseGuidEntityConfiguration<AnnouncementAttachment>
{
    protected override void ConfigureEntity(EntityTypeBuilder<AnnouncementAttachment> builder)
    {
        builder.ToTable("AnnouncementAttachments");

        #region Owned Types

        builder.OwnsOne(a => a.File, file =>
        {
            file.Property(f => f.FileName)
                .HasColumnName("FileName")
                .IsRequired()
                .HasMaxLength(256);

            file.Property(f => f.FileExtension)
                .HasColumnName("FileExtension")
                .IsRequired()
                .HasMaxLength(20);

            file.Property(f => f.FileSize)
                .HasColumnName("FileSize")
                .IsRequired();

            file.Property(f => f.FilePath)
                .HasColumnName("FilePath")
                .IsRequired()
                .HasMaxLength(1000);
        });

        #endregion
    }
}
