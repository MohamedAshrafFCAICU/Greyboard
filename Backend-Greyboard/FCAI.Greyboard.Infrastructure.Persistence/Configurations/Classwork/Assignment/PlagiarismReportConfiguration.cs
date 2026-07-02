using FCAI.Greyboard.Domain.Entities.Classwork.Assignment;
using Greyboard.Infrastructure.Persistence.Configurations;
using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;

namespace FCAI.Greyboard.Infrastructure.Persistence.Configurations.Classwork.Assignment;

public class PlagiarismReportConfiguration : BaseGuidEntityConfiguration<PlagiarismReport>
{
    protected override void ConfigureEntity(EntityTypeBuilder<PlagiarismReport> builder)
    {
        builder.ToTable("PlagiarismReports");

        #region Properties

        builder.Property(r => r.Confidence)
            .HasPrecision(5, 2)
            .IsRequired();

        builder.Property(r => r.Category)
            .IsRequired()
            .HasMaxLength(100);

        builder.Property(r => r.RiskScore)
            .HasPrecision(5, 2)
            .IsRequired();

        builder.Property(r => r.ReportJson)
            .HasColumnType("nvarchar(max)")
            .IsRequired();

        builder.Property(r => r.IsCheated)
            .IsRequired()
            .HasDefaultValue(false);

        #endregion
    }
}
