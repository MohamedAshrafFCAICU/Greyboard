using FCAI.Greyboard.Domain.Entities.Classwork.Attendance;
using Greyboard.Infrastructure.Persistence.Configurations;
using Greyboard.Infrastructure.Persistence.Identity;
using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;

namespace FCAI.Greyboard.Infrastructure.Persistence.Configurations.Classwork.Attendance;

public class QRCodeScanConfiguration : BaseGuidEntityConfiguration<QRCodeScan>
{
    protected override void ConfigureEntity(EntityTypeBuilder<QRCodeScan> builder)
    {
        builder.ToTable("QRCodeScans");

        #region Relationships

        builder.HasOne<ApplicationUser>()
            .WithMany()
            .HasForeignKey(s => s.StudentUserId)
            .OnDelete(DeleteBehavior.Restrict);

        #endregion

        #region Indexes

        builder.HasIndex(s => new { s.QRCodeId, s.StudentUserId })
            .IsUnique()
            .HasDatabaseName("IX_QRCodeScans_QRCodeId_StudentUserId");

        #endregion
    }
}
