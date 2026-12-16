using Greyboard.Domain.Entities.CourseManagement;
using Greyboard.Domain.Entities.CourseManagement.Enums;
using Greyboard.Infrastructure.Persistence.Configurations;
using Greyboard.Infrastructure.Persistence.Identity;
using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;

namespace FCAI.Greyboard.Infrastructure.Persistence.Configurations.CourseManagement;

public class CourseConfiguration : BaseGuidEntityConfiguration<Course>
{
    protected override void ConfigureEntity(EntityTypeBuilder<Course> builder)
    {
        builder.ToTable("Courses");

        #region Properties

        builder.Property(c => c.CourseName)
            .IsRequired()
            .HasMaxLength(256);

        builder.Property(c => c.CourseCode)
            .HasMaxLength(50);

        builder.Property(c => c.Description)
            .HasMaxLength(2000);

        builder.Property(c => c.CoverImageUrl)
            .HasMaxLength(500);

        builder.Property(c => c.GeneratedCode)
            .IsRequired()
            .HasMaxLength(10);

        builder.Property(c => c.SpecifiedDomain)
            .HasMaxLength(256);

        builder.Property(c => c.CoursePolicy)
            .HasColumnType("nvarchar(max)");

        builder.Property(c => c.GradingPolicy)
            .HasColumnType("nvarchar(max)");

        builder.Property(c => c.AllowDownloads)
            .IsRequired()
            .HasDefaultValue(false);

        builder.Property(c => c.RestrictToSingleDevice)
            .IsRequired()
            .HasDefaultValue(false);

        #endregion

        #region Enum Conversions

        builder.Property(c => c.Status)
            .HasConversion<string>()
            .HasMaxLength(50)
            .IsRequired();

        builder.Property(c => c.Visibility)
            .HasConversion<string>()
            .HasMaxLength(50)
            .IsRequired();

        builder.Property(c => c.IdGenType)
            .HasConversion<string>()
            .HasMaxLength(50)
            .IsRequired();

        #endregion

        #region Relationships

        builder.HasOne<ApplicationUser>()
            .WithMany()
            .HasForeignKey(c => c.CreatorId)
            .OnDelete(DeleteBehavior.Restrict);

        #endregion

        #region Indexes

        builder.HasIndex(c => c.GeneratedCode)
            .IsUnique()
            .HasDatabaseName("IX_Courses_GeneratedCode");

        #endregion
    }
}
