using Greyboard.Domain.Entities.CourseManagement;
using Greyboard.Infrastructure.Persistence.Configurations;
using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;

namespace FCAI.Greyboard.Infrastructure.Persistence.Configurations.CourseManagement;

public class MaterialModuleConfiguration : BaseGuidEntityConfiguration<MaterialModule>
{
    protected override void ConfigureEntity(EntityTypeBuilder<MaterialModule> builder)
    {
        builder.ToTable("MaterialModules");

        #region Properties

        builder.Property(m => m.Name)
            .IsRequired()
            .HasMaxLength(256);

        builder.Property(m => m.Description)
            .HasMaxLength(1000);

        #endregion

        #region Relationships

        builder.HasOne<Course>()
            .WithMany(c => c.Modules)
            .HasForeignKey(m => m.CourseId)
            .OnDelete(DeleteBehavior.Cascade);

        #endregion

        #region Indexes

        builder.HasIndex(m => m.CourseId)
            .HasDatabaseName("IX_MaterialModules_CourseId");

        #endregion
    }
}
