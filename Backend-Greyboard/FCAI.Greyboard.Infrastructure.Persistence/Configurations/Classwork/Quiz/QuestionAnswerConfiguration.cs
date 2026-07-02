using FCAI.Greyboard.Domain.Entities.Classwork.Quiz;
using Greyboard.Infrastructure.Persistence.Configurations;
using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;

namespace FCAI.Greyboard.Infrastructure.Persistence.Configurations.Classwork.Quiz;

public class QuestionAnswerConfiguration : BaseGuidEntityConfiguration<QuestionAnswer>
{
    protected override void ConfigureEntity(EntityTypeBuilder<QuestionAnswer> builder)
    {
        builder.ToTable("QuestionAnswers");

        #region Properties

        builder.Property(a => a.TextAnswer)
            .HasColumnType("nvarchar(max)");

        builder.Property(a => a.Score)
            .HasPrecision(8, 2);

        #endregion

        #region Relationships

        builder.HasOne<QuizQuestion>()
            .WithMany()
            .HasForeignKey(a => a.QuizQuestionId)
            .OnDelete(DeleteBehavior.NoAction);

        #endregion
    }
}
