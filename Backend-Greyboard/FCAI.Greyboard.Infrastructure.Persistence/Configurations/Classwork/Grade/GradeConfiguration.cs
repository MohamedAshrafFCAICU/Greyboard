using FCAI.Greyboard.Domain.Entities.Classwork.Grade;
using FCAI.Greyboard.Domain.Entities.Classwork.Grade.Enums;
using Greyboard.Infrastructure.Persistence.Configurations;
using Greyboard.Infrastructure.Persistence.Identity;
using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;

namespace FCAI.Greyboard.Infrastructure.Persistence.Configurations.Classwork.Grade;

public class GradeConfiguration : BaseGuidEntityConfiguration<FCAI.Greyboard.Domain.Entities.Classwork.Grade.Grade>
{
    protected override void ConfigureEntity(EntityTypeBuilder<FCAI.Greyboard.Domain.Entities.Classwork.Grade.Grade> builder)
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
