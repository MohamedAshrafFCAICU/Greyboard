using Greyboard.Domain.Entities.Classwork;
using Greyboard.Infrastructure.Persistence.Configurations;
using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;

namespace FCAI.Greyboard.Infrastructure.Persistence.Configurations.Classwork;

public class AttendanceConfiguration : BaseGuidEntityConfiguration<Attendance>
{
    protected override void ConfigureEntity(EntityTypeBuilder<Attendance> builder)
    {
        builder.ToTable("Attendances");

        #region Properties

        builder.Property(a => a.TopicName)
            .IsRequired()
            .HasMaxLength(256);

        builder.Property(a => a.Points)
            .IsRequired()
            .HasPrecision(8, 2);

        #endregion

        #region Relationships

        builder.HasMany(a => a.QRCodes)
            .WithOne()
            .HasForeignKey(q => q.AttendanceId)
            .OnDelete(DeleteBehavior.Cascade);

        #endregion

        #region Indexes

        builder.HasIndex(a => a.CourseId)
            .HasDatabaseName("IX_Attendances_CourseId");

        builder.HasIndex(a => new { a.CourseId, a.TopicName })
            .IsUnique()
            .HasDatabaseName("IX_Attendances_CourseId_TopicName");

        #endregion
    }
}
