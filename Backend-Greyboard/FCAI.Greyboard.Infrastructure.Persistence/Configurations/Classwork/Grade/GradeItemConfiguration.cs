using FCAI.Greyboard.Domain.Entities.Classwork.Assignment;
using FCAI.Greyboard.Domain.Entities.Classwork.Attendance;
using FCAI.Greyboard.Domain.Entities.Classwork.Grade;
using FCAI.Greyboard.Domain.Entities.Classwork.Quiz;
using FCAI.Greyboard.Domain.Entities.Classwork.Grade.Enums;
using Greyboard.Infrastructure.Persistence.Configurations;
using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;

namespace FCAI.Greyboard.Infrastructure.Persistence.Configurations.Classwork.Grade;

public class GradeItemConfiguration : BaseGuidEntityConfiguration<GradeItem>
{
    protected override void ConfigureEntity(EntityTypeBuilder<GradeItem> builder)
    {
        builder.ToTable("GradeItems");

        #region Properties

        builder.Property(g => g.Name)
            .IsRequired()
            .HasMaxLength(256);

        builder.Property(g => g.TotalPoints)
            .IsRequired()
            .HasPrecision(8, 2);

        builder.Property(g => g.OrderIndex)
            .IsRequired();

        #endregion

        #region Enum Conversions

        builder.Property(g => g.Type)
            .HasConversion<string>()
            .HasMaxLength(50)
            .IsRequired();

        #endregion

        #region Relationships

        builder.HasOne<FCAI.Greyboard.Domain.Entities.Classwork.Assignment.Assignment>()
            .WithOne(a => a.GradeItem)
            .HasForeignKey<GradeItem>(g => g.AssignmentId)
            .OnDelete(DeleteBehavior.NoAction);

        builder.HasOne<FCAI.Greyboard.Domain.Entities.Classwork.Quiz.Quiz>()
            .WithOne(q => q.GradeItem)
            .HasForeignKey<GradeItem>(g => g.QuizId)
            .OnDelete(DeleteBehavior.NoAction);

        builder.HasOne<FCAI.Greyboard.Domain.Entities.Classwork.Attendance.Attendance>()
            .WithOne(a => a.GradeItem)
            .HasForeignKey<GradeItem>(g => g.AttendanceId)
            .OnDelete(DeleteBehavior.NoAction);

        builder.HasMany(g => g.Grades)
            .WithOne()
            .HasForeignKey(gr => gr.GradeItemId)
            .OnDelete(DeleteBehavior.Cascade);

        #endregion

        #region Indexes

        builder.HasIndex(g => g.CourseId)
            .HasDatabaseName("IX_GradeItems_CourseId");

        #endregion
    }
}
