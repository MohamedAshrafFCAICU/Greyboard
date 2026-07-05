using FCAI.Greyboard.Domain.Entities.Classwork.Assignment;
using Greyboard.Infrastructure.Persistence.Configurations;
using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;

namespace FCAI.Greyboard.Infrastructure.Persistence.Configurations.Classwork.Assignment;

public class AssignmentSubmissionAttachmentConfiguration : BaseGuidEntityConfiguration<AssignmentSubmissionAttachment>
{
    protected override void ConfigureEntity(EntityTypeBuilder<AssignmentSubmissionAttachment> builder)
    {
        builder.ToTable("AssignmentSubmissionAttachments");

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
