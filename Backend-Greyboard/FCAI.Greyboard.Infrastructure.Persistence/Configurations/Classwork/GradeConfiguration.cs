using Greyboard.Domain.Entities.Classwork;
using Greyboard.Infrastructure.Persistence.Configurations;
using Greyboard.Infrastructure.Persistence.Identity;
using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;

namespace FCAI.Greyboard.Infrastructure.Persistence.Configurations.Classwork;

public class GradeConfiguration : BaseGuidEntityConfiguration<Grade>
{
    protected override void ConfigureEntity(EntityTypeBuilder<Grade> builder)
    {
        builder.ToTable("Grades");

        #region Properties

        builder.Property(g => g.Score)
            .IsRequired()
            .HasPrecision(8, 2);

        #endregion

        #region Relationships

        builder.HasOne<ApplicationUser>()
            .WithMany()
            .HasForeignKey(g => g.StudentUserId)
            .OnDelete(DeleteBehavior.Restrict);

        #endregion

        #region Indexes

        builder.HasIndex(g => new { g.GradeItemId, g.StudentUserId })
            .IsUnique()
            .HasDatabaseName("IX_Grades_GradeItemId_StudentUserId");

        #endregion
    }
}
