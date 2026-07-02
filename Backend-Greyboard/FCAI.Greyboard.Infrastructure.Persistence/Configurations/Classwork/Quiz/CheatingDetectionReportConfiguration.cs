using FCAI.Greyboard.Domain.Entities.Classwork.Quiz;
using Greyboard.Infrastructure.Persistence.Configurations;
using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;

namespace FCAI.Greyboard.Infrastructure.Persistence.Configurations.Classwork.Quiz;

public class CheatingDetectionReportConfiguration : BaseGuidEntityConfiguration<CheatingDetectionReport>
{
    protected override void ConfigureEntity(EntityTypeBuilder<CheatingDetectionReport> builder)
    {
        builder.ToTable("CheatingDetectionReports");

        #region Properties

        builder.Property(r => r.RiskScore)
            .HasPrecision(5, 2)
            .IsRequired();

        builder.Property(r => r.SuspiciousBehavior)
            .IsRequired()
            .HasColumnType("nvarchar(max)");

        builder.Property(r => r.DetectedObjects)
            .IsRequired()
            .HasColumnType("nvarchar(max)");

        builder.Property(r => r.ReportJson)
            .HasColumnType("nvarchar(max)")
            .IsRequired();

        #endregion
    }
}
