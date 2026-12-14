using Greyboard.Domain.Entities.Notifications;
using Greyboard.Domain.Entities.Notifications.Enums;
using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;

namespace FCAI.Greyboard.Infrastructure.Persistence.Configurations.Identity;

public class EmailVerificationTokenConfiguration : IEntityTypeConfiguration<EmailVerificationToken>
{
    public void Configure(EntityTypeBuilder<EmailVerificationToken> builder)
    {
        builder.ToTable("EmailVerificationTokens");

        builder.HasKey(e => e.Id);

        builder.Property(e => e.UserId)
            .IsRequired()
            .HasMaxLength(450);

        builder.Property(e => e.Token)
            .IsRequired()
            .HasMaxLength(2048); // ASP.NET Identity tokens can be very long

        builder.Property(e => e.NewEmail)
            .HasMaxLength(256);

        builder.Property(e => e.Purpose)
            .IsRequired()
            .HasDefaultValue(EmailVerificationPurpose.EmailConfirmation);

        builder.Property(e => e.OtpHash)
            .HasMaxLength(128);

        builder.Property(e => e.FailedAttempts)
            .IsRequired()
            .HasDefaultValue(0);

        builder.Property(e => e.ExpiresAt)
            .IsRequired();

        builder.Property(e => e.IsUsed)
            .IsRequired()
            .HasDefaultValue(false);

        builder.HasIndex(e => e.UserId);
        builder.HasIndex(e => new { e.Id, e.IsUsed, e.ExpiresAt });
        builder.HasIndex(e => new { e.UserId, e.Purpose, e.IsUsed, e.CreatedOn });
    }
}
