using Greyboard.Domain.Entities.Notifications.Enums;

namespace FCAI.Greyboard.Application.Abstraction.SharedKernel.Services
{
    /// <summary>
    /// Email service abstraction
    /// </summary>
    public interface IEmailService
    {
        /// <summary>
        /// Sends a single email
        /// </summary>
        Task<EmailResult> SendEmailAsync(EmailMessage message, CancellationToken cancellationToken = default);

        /// <summary>
        /// Sends multiple emails (batch)
        /// </summary>
        Task<IEnumerable<EmailResult>> SendBatchEmailsAsync(IEnumerable<EmailMessage> messages,
            CancellationToken cancellationToken = default);

        /// <summary>
        /// Sends email using a template
        /// </summary>
        Task<EmailResult> SendTemplatedEmailAsync(TemplatedEmailMessage message,
            CancellationToken cancellationToken = default);

        /// <summary>
        /// Queues email for background sending
        /// </summary>
        Task<string> QueueEmailAsync(EmailMessage message, CancellationToken cancellationToken = default);

        /// <summary>
        /// Gets email sending status
        /// </summary>
        Task<EmailStatus> GetEmailStatusAsync(string emailId, CancellationToken cancellationToken = default);
    }

    /// <summary>
    /// Email message model
    /// </summary>
    public class EmailMessage
    {
        public string To { get; set; } = string.Empty;
        public IEnumerable<string>? Cc { get; set; }
        public IEnumerable<string>? Bcc { get; set; }
        public string Subject { get; set; } = string.Empty;
        public string Body { get; set; } = string.Empty;
        public bool IsHtml { get; set; } = true;
        public string? FromAddress { get; set; }
        public string? FromName { get; set; }
        public string? ReplyTo { get; set; }
        public IEnumerable<EmailAttachment>? Attachments { get; set; }
        public Dictionary<string, string>? Headers { get; set; }
        public EmailPriority Priority { get; set; } = EmailPriority.Normal;
    }

    /// <summary>
    /// Templated email message
    /// </summary>
    public class TemplatedEmailMessage : EmailMessage
    {
        public EmailTemplateType TemplateType { get; set; }
        public Dictionary<string, object> TemplateData { get; set; } = [];
    }

    /// <summary>
    /// Email attachment
    /// </summary>
    public class EmailAttachment
    {
        public string FileName { get; set; } = string.Empty;
        public byte[] Content { get; set; } = [];
        public string ContentType { get; set; } = "application/octet-stream";
        public bool IsInline { get; set; }
        public string? ContentId { get; set; }
    }

    /// <summary>
    /// Email sending result
    /// </summary>
    public class EmailResult
    {
        public bool Success { get; set; }
        public string? MessageId { get; set; }
        public string? ErrorMessage { get; set; }
        public string? ErrorCode { get; set; }
        public DateTime SentAt { get; set; }

        public static EmailResult SuccessResult(string messageId) => new()
        {
            Success = true,
            MessageId = messageId,
            SentAt = DateTime.UtcNow
        };

        public static EmailResult FailureResult(string errorMessage, string? errorCode = null) => new()
        {
            Success = false,
            ErrorMessage = errorMessage,
            ErrorCode = errorCode,
            SentAt = DateTime.UtcNow
        };
    }

    /// <summary>
    /// Email status for tracking
    /// </summary>
    public class EmailStatus
    {
        public string EmailId { get; set; } = string.Empty;
        public EmailStatusType Status { get; set; }
        public DateTime? SentAt { get; set; }
        public DateTime? DeliveredAt { get; set; }
        public DateTime? OpenedAt { get; set; }
        public string? ErrorMessage { get; set; }
    }

    public enum EmailStatusType
    {
        Queued,
        Sending,
        Sent,
        Delivered,
        Opened,
        Clicked,
        Bounced,
        Failed,
        Spam
    }

    public enum EmailPriority
    {
        Low,
        Normal,
        High
    }
}
