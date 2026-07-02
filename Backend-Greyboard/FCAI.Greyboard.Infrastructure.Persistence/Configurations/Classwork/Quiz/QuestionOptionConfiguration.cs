using FCAI.Greyboard.Domain.Entities.Classwork.Quiz;
using Greyboard.Infrastructure.Persistence.Configurations;
using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;

namespace FCAI.Greyboard.Infrastructure.Persistence.Configurations.Classwork.Quiz;

public class QuestionOptionConfiguration : BaseGuidEntityConfiguration<QuestionOption>
{
    protected override void ConfigureEntity(EntityTypeBuilder<QuestionOption> builder)
    {
        builder.ToTable("QuestionOptions");

        #region Properties

        builder.Property(o => o.OrderIndex)
            .IsRequired();

        builder.Property(o => o.OptionText)
            .IsRequired()
            .HasMaxLength(1000);

        #endregion
    }
}
