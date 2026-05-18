using Greyboard.Domain.Entities.Classwork;
using Greyboard.Domain.Entities.Classwork.Enums;
using Greyboard.Infrastructure.Persistence.Configurations;
using Greyboard.Infrastructure.Persistence.Identity;
using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;

namespace FCAI.Greyboard.Infrastructure.Persistence.Configurations.Classwork;

public class AssignmentSubmissionConfiguration : BaseGuidEntityConfiguration<AssignmentSubmission>
{
    protected override void ConfigureEntity(EntityTypeBuilder<AssignmentSubmission> builder)
    {
        builder.ToTable("AssignmentSubmissions");

        #region Properties

        builder.Property(s => s.Grade)
            .HasPrecision(8, 2);

        #endregion

        #region Enum Conversions

        builder.Property(s => s.Status)
            .HasConversion<string>()
            .HasMaxLength(50)
            .IsRequired();

        #endregion

        #region Relationships

        builder.HasOne<ApplicationUser>()
            .WithMany()
            .HasForeignKey(s => s.StudentUserId)
            .OnDelete(DeleteBehavior.Restrict);

        builder.HasOne<ApplicationUser>()
            .WithMany()
            .HasForeignKey(s => s.GradedByUserId)
            .OnDelete(DeleteBehavior.NoAction);

        builder.HasMany(s => s.Attachments)
            .WithOne()
            .HasForeignKey(a => a.AssignmentSubmissionId)
            .OnDelete(DeleteBehavior.Cascade);

        builder.HasOne(s => s.PlagiarismReport)
            .WithOne()
            .HasForeignKey<PlagiarismReport>(r => r.AssignmentSubmissionId)
            .OnDelete(DeleteBehavior.Cascade);

        #endregion

        #region Indexes

        builder.HasIndex(s => new { s.AssignmentId, s.StudentUserId })
            .IsUnique()
            .HasDatabaseName("IX_AssignmentSubmissions_AssignmentId_StudentUserId");

        #endregion
    }
}
