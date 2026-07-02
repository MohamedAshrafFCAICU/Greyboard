using FCAI.Greyboard.Domain.Entities.Classwork.Attendance;
using Greyboard.Infrastructure.Persistence.Configurations;
using Greyboard.Infrastructure.Persistence.Identity;
using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;

namespace FCAI.Greyboard.Infrastructure.Persistence.Configurations.Classwork.Attendance;

public class QRCodeConfiguration : BaseGuidEntityConfiguration<QRCode>
{
    protected override void ConfigureEntity(EntityTypeBuilder<QRCode> builder)
    {
        builder.ToTable("QRCodes");

        #region Properties

        builder.Property(q => q.GeneratedCode)
            .IsRequired()
            .HasMaxLength(64);

        builder.Property(q => q.DurationBeforeExpiration)
            .IsRequired();

        #endregion

        #region Relationships

        builder.HasOne<ApplicationUser>()
            .WithMany()
            .HasForeignKey(q => q.GeneratedByUserId)
            .OnDelete(DeleteBehavior.Restrict);

        builder.HasMany(q => q.Scans)
            .WithOne()
            .HasForeignKey(s => s.QRCodeId)
            .OnDelete(DeleteBehavior.Cascade);

        #endregion
    }
}
