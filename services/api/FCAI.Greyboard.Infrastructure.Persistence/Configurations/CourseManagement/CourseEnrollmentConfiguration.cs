using Greyboard.Domain.Entities.CourseManagement;
using Greyboard.Domain.Entities.CourseManagement.Enums;
using Greyboard.Infrastructure.Persistence.Identity;
using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;

namespace FCAI.Greyboard.Infrastructure.Persistence.Configurations.CourseManagement;

public class CourseEnrollmentConfiguration : IEntityTypeConfiguration<CourseEnrollment>
{
    public void Configure(EntityTypeBuilder<CourseEnrollment> builder)
    {
        builder.ToTable("CourseEnrollments");

        #region Composite Primary Key

        builder.HasKey(e => new { e.CourseId, e.UserId });

        #endregion

        #region Properties

        builder.Property(e => e.StudentIdInCourse)
            .HasMaxLength(50);

        builder.Property(e => e.RejectionReason)
            .HasMaxLength(500);

        builder.Property(e => e.BoundDeviceId)
            .HasMaxLength(256);

        builder.Property(e => e.BoundDeviceName)
            .HasMaxLength(256);

        builder.Property(e => e.BoundDevicePlatform)
            .HasMaxLength(64);

        #endregion

        #region Enum Conversions

        builder.Property(e => e.EnrollmentStatus)
            .HasConversion<string>()
            .HasMaxLength(50)
            .IsRequired();

        builder.Property(e => e.Role)
            .HasConversion<string>()
            .HasMaxLength(50)
            .IsRequired();

        #endregion

        #region Audit Properties

        builder.Property(e => e.CreatedBy)
            .HasMaxLength(256)
            .IsRequired();

        builder.Property(e => e.CreatedOn)
            .IsRequired();

        builder.Property(e => e.LastModifiedBy)
            .HasMaxLength(256);

        builder.Property(e => e.DeletedBy)
            .HasMaxLength(256);

        #endregion

        #region Relationships

        builder.HasOne<Course>()
            .WithMany(c => c.Enrollments)
            .HasForeignKey(e => e.CourseId)
            .OnDelete(DeleteBehavior.Cascade);

        builder.HasOne<ApplicationUser>()
            .WithMany()
            .HasForeignKey(e => e.UserId)
            .OnDelete(DeleteBehavior.Restrict);

        builder.HasOne<ApplicationUser>()
            .WithMany()
            .HasForeignKey(e => e.RespondedById)
            .OnDelete(DeleteBehavior.NoAction);

        #endregion

        #region Indexes

        builder.HasIndex(e => new { e.CourseId, e.EnrollmentStatus })
            .HasDatabaseName("IX_CourseEnrollments_CourseId_Status");

        builder.HasIndex(e => e.UserId)
            .HasDatabaseName("IX_CourseEnrollments_UserId");

        #endregion

        #region Query Filters

        builder.HasQueryFilter(e => !e.IsDeleted);

        #endregion
    }
}
