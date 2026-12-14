using Greyboard.Domain.Entities.Notifications.Enums;
using Greyboard.Domain.SharedKernel.Base;

namespace Greyboard.Domain.Entities.Notifications;

public class EmailVerificationToken : Entity<Guid>
{
    public string UserId { get; set; } = string.Empty;
    public string Token { get; set; } = string.Empty;
    public string? NewEmail { get; set; }
    public EmailVerificationPurpose Purpose { get; set; } = EmailVerificationPurpose.EmailConfirmation;
    public string? OtpHash { get; set; }
    public DateTime? OtpExpiresAt { get; set; }
    public int FailedAttempts { get; set; }
    public DateTime ExpiresAt { get; set; }
    public bool IsUsed { get; set; }
    public DateTime? UsedAt { get; set; }

    public EmailVerificationToken()
    {
        Id = Guid.NewGuid();
    }
}
