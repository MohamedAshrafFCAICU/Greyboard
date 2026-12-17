using Greyboard.Domain.Entities.CourseManagement;
using Greyboard.Infrastructure.Persistence.Configurations;
using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;

namespace FCAI.Greyboard.Infrastructure.Persistence.Configurations.CourseManagement;

public class CourseMaterialConfiguration : BaseGuidEntityConfiguration<CourseMaterial>
{
    protected override void ConfigureEntity(EntityTypeBuilder<CourseMaterial> builder)
    {
        builder.ToTable("CourseMaterials");

        #region Properties

        builder.Property(m => m.FileName)
            .IsRequired()
            .HasMaxLength(256);

        builder.Property(m => m.FilePath)
            .IsRequired()
            .HasMaxLength(500);

        builder.Property(m => m.FileExtension)
            .IsRequired()
            .HasMaxLength(20);

        builder.Property(m => m.ExternalUrlContent)
            .HasMaxLength(2000);

        builder.Property(m => m.IsDownloadable)
            .IsRequired()
            .HasDefaultValue(false);

        builder.Property(m => m.IsScreenProtected)
            .IsRequired()
            .HasDefaultValue(false);

        #endregion

        #region Relationships

        builder.HasOne<MaterialModule>()
            .WithMany(m => m.Materials)
            .HasForeignKey(cm => cm.ModuleId)
            .OnDelete(DeleteBehavior.Cascade);

        #endregion

        #region Indexes

        builder.HasIndex(m => m.ModuleId)
            .HasDatabaseName("IX_CourseMaterials_ModuleId");

        #endregion
    }
}
