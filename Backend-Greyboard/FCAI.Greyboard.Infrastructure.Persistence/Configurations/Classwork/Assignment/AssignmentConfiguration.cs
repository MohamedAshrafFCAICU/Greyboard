using FCAI.Greyboard.Domain.Entities.Classwork.Assignment;
using FCAI.Greyboard.Domain.Entities.Classwork.Assignment.Enums;
using Greyboard.Infrastructure.Persistence.Configurations;
using Greyboard.Infrastructure.Persistence.Identity;
using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;

namespace FCAI.Greyboard.Infrastructure.Persistence.Configurations.Classwork.Assignment;

public class AssignmentConfiguration : BaseGuidEntityConfiguration<FCAI.Greyboard.Domain.Entities.Classwork.Assignment.Assignment>
{
    protected override void ConfigureEntity(EntityTypeBuilder<FCAI.Greyboard.Domain.Entities.Classwork.Assignment.Assignment> builder)
    {
        builder.ToTable("Assignments");

        #region Properties

        builder.Property(a => a.Title)
            .IsRequired()
            .HasMaxLength(256);

        builder.Property(a => a.DueDate)
            .IsRequired();

        builder.Property(a => a.Instructions)
            .HasColumnType("nvarchar(max)");

        builder.Property(a => a.LatePenaltyPercentagePerDay)
            .HasPrecision(5, 2);

        builder.Property(a => a.PlagiarismRiskThreshold)
            .HasPrecision(5, 2);

        #endregion

        #region Enum Conversions

        builder.Property(a => a.Status)
            .HasConversion<string>()
            .HasMaxLength(50)
            .IsRequired();

        builder.Property(a => a.PlagiarismCheckStatus)
            .HasConversion<string>()
            .HasMaxLength(50)
            .IsRequired()
            .HasDefaultValue(PlagiarismCheckStatus.NotSent);

        #endregion

        #region Relationships

        builder.HasOne<ApplicationUser>()
            .WithMany()
            .HasForeignKey(a => a.CreatedByUserId)
            .OnDelete(DeleteBehavior.Restrict);

        builder.HasMany(a => a.Attachments)
            .WithOne()
            .HasForeignKey(att => att.AssignmentId)
            .OnDelete(DeleteBehavior.Cascade);

        builder.HasMany(a => a.Submissions)
            .WithOne()
            .HasForeignKey(s => s.AssignmentId)
            .OnDelete(DeleteBehavior.Cascade);

        #endregion

        #region Indexes

        builder.HasIndex(a => a.CourseId)
            .HasDatabaseName("IX_Assignments_CourseId");

        builder.HasIndex(a => new { a.CourseId, a.Status })
            .HasDatabaseName("IX_Assignments_CourseId_Status");

        #endregion
    }
}
