using FCAI.Greyboard.Domain.Entities.Classwork.Quiz;
using FCAI.Greyboard.Domain.Entities.Classwork.Quiz.Enums;
using Greyboard.Infrastructure.Persistence.Configurations;
using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;

namespace FCAI.Greyboard.Infrastructure.Persistence.Configurations.Classwork.Quiz;

public class QuizQuestionConfiguration : BaseGuidEntityConfiguration<QuizQuestion>
{
    protected override void ConfigureEntity(EntityTypeBuilder<QuizQuestion> builder)
    {
        builder.ToTable("QuizQuestions");

        #region Properties

        builder.Property(q => q.OrderIndex)
            .IsRequired();

        builder.Property(q => q.Points)
            .HasPrecision(8, 2)
            .IsRequired();

        builder.Property(q => q.QuestionText)
            .IsRequired()
            .HasColumnType("nvarchar(max)");

        builder.Property(q => q.AttachmentPath)
            .HasMaxLength(1000);

        builder.Property(q => q.CorrectAnswer)
            .HasColumnType("nvarchar(max)");

        #endregion

        #region Enum Conversions

        builder.Property(q => q.QuestionType)
            .HasConversion<string>()
            .HasMaxLength(50)
            .IsRequired();

        #endregion

        #region Relationships

        builder.HasMany(q => q.Options)
            .WithOne()
            .HasForeignKey(o => o.QuizQuestionId)
            .OnDelete(DeleteBehavior.Cascade);

        #endregion
    }
}
