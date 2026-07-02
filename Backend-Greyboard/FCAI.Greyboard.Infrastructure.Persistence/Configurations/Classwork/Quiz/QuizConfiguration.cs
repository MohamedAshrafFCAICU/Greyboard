using FCAI.Greyboard.Domain.Entities.Classwork.Quiz;
using FCAI.Greyboard.Domain.Entities.Classwork.Quiz.Enums;
using Greyboard.Infrastructure.Persistence.Configurations;
using Greyboard.Infrastructure.Persistence.Identity;
using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;

namespace FCAI.Greyboard.Infrastructure.Persistence.Configurations.Classwork.Quiz;

public class QuizConfiguration : BaseGuidEntityConfiguration<FCAI.Greyboard.Domain.Entities.Classwork.Quiz.Quiz>
{
    protected override void ConfigureEntity(EntityTypeBuilder<FCAI.Greyboard.Domain.Entities.Classwork.Quiz.Quiz> builder)
    {
        builder.ToTable("Quizzes");

        #region Properties

        builder.Property(q => q.Title)
            .IsRequired()
            .HasMaxLength(256);

        builder.Property(q => q.Description)
            .HasMaxLength(2000);

        builder.Property(q => q.StartDateTime)
            .IsRequired();

        builder.Property(q => q.DurationMinutes)
            .IsRequired();

        builder.Property(q => q.RiskScore)
            .HasPrecision(5, 2);

        #endregion

        #region Enum Conversions

        builder.Property(q => q.QuizType)
            .HasConversion<string>()
            .HasMaxLength(50)
            .IsRequired();

        builder.Property(q => q.Status)
            .HasConversion<string>()
            .HasMaxLength(50)
            .IsRequired();

        #endregion

        #region Relationships

        builder.HasOne<ApplicationUser>()
            .WithMany()
            .HasForeignKey(q => q.CreatedByUserId)
            .OnDelete(DeleteBehavior.Restrict);

        builder.HasMany(q => q.Questions)
            .WithOne()
            .HasForeignKey(qq => qq.QuizId)
            .OnDelete(DeleteBehavior.Cascade);

        builder.HasMany(q => q.Submissions)
            .WithOne()
            .HasForeignKey(s => s.QuizId)
            .OnDelete(DeleteBehavior.Cascade);

        #endregion

        #region Indexes

        builder.HasIndex(q => q.CourseId)
            .HasDatabaseName("IX_Quizzes_CourseId");

        #endregion
    }
}
