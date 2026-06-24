using Greyboard.Domain.Entities.Classwork;
using Greyboard.Domain.Entities.Classwork.Enums;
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

        builder.Property(g => g.GradingStatus)
            .HasConversion<string>()
            .HasMaxLength(50)
            .IsRequired();

        builder.Property(g => g.GradedAt);

        #endregion

        #region Relationships

        builder.HasOne<ApplicationUser>()
            .WithMany()
            .HasForeignKey(g => g.StudentUserId)
            .OnDelete(DeleteBehavior.Restrict);

        builder.HasOne<ApplicationUser>()
            .WithMany()
            .HasForeignKey(g => g.GradedByUserId)
            .OnDelete(DeleteBehavior.NoAction);

        #endregion

        #region Indexes

        builder.HasIndex(g => new { g.GradeItemId, g.StudentUserId })
            .IsUnique()
            .HasDatabaseName("IX_Grades_GradeItemId_StudentUserId");

        #endregion
    }
}
