using Greyboard.Domain.Entities.Classwork;
using Greyboard.Domain.Entities.Classwork.Enums;
using Greyboard.Infrastructure.Persistence.Configurations;
using Greyboard.Infrastructure.Persistence.Identity;
using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;

namespace FCAI.Greyboard.Infrastructure.Persistence.Configurations.Classwork;

public class QuizSubmissionConfiguration : BaseGuidEntityConfiguration<QuizSubmission>
{
    protected override void ConfigureEntity(EntityTypeBuilder<QuizSubmission> builder)
    {
        builder.ToTable("QuizSubmissions");

        #region Properties

        builder.Property(s => s.SubmissionDateTime)
            .IsRequired();

        builder.Property(s => s.VideoPath)
            .HasMaxLength(1000);

        builder.Property(s => s.TotalScore)
            .HasPrecision(8, 2);

        #endregion

        #region Enum Conversions

        builder.Property(s => s.Status)
            .HasConversion<string>()
            .HasMaxLength(50)
            .IsRequired();

        builder.Property(s => s.GradingStatus)
            .HasConversion<string>()
            .HasMaxLength(50)
            .IsRequired();

        #endregion

        #region Relationships

        builder.HasOne<ApplicationUser>()
            .WithMany()
            .HasForeignKey(s => s.StudentUserId)
            .OnDelete(DeleteBehavior.Restrict);

        builder.HasMany(s => s.Answers)
            .WithOne()
            .HasForeignKey(a => a.QuizSubmissionId)
            .OnDelete(DeleteBehavior.Cascade);

        builder.HasOne(s => s.CheatingDetectionReport)
            .WithOne()
            .HasForeignKey<CheatingDetectionReport>(r => r.QuizSubmissionId)
            .OnDelete(DeleteBehavior.Cascade);

        #endregion

        #region Indexes

        builder.HasIndex(s => new { s.QuizId, s.StudentUserId })
            .IsUnique()
            .HasDatabaseName("IX_QuizSubmissions_QuizId_StudentUserId");

        #endregion
    }
}
