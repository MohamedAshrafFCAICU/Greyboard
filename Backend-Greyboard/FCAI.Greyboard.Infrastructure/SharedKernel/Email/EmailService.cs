// Infrastructure/SharedKernel/Email/EmailService.cs
using FCAI.Greyboard.Application.Abstraction.SharedKernel.Services;
using MailKit.Net.Smtp;
using MailKit.Security;
using Microsoft.Extensions.Logging;
using Microsoft.Extensions.Options;
using MimeKit;

namespace Greyboard.Infrastructure.SharedKernel.Email;

/// <summary>
/// Email service implementation using MailKit
/// </summary>
public class EmailService : IEmailService
{
    private readonly EmailSettings _settings;
    private readonly ILogger<EmailService> _logger;
    private readonly ILoggingService _loggingService;

    public EmailService(
        IOptions<EmailSettings> settings,
        ILogger<EmailService> logger,
        ILoggingService loggingService)
    {
        _settings = settings.Value;
        _logger = logger;
        _loggingService = loggingService;
    }

    public async Task<EmailResult> SendEmailAsync(EmailMessage message, CancellationToken cancellationToken = default)
    {
        try
        {
            var email = CreateMimeMessage(message);

            using var smtp = new SmtpClient();
            await ConnectAsync(smtp, cancellationToken);

            var response = await smtp.SendAsync(email, cancellationToken);
            await smtp.DisconnectAsync(true, cancellationToken);

            _loggingService.LogAudit("EmailSent", "System", "Email", message.To,
                new Dictionary<string, object>
                {
                    ["Subject"] = message.Subject,
                    ["To"] = message.To
                });

            return EmailResult.SuccessResult(response);
        }
        catch (Exception ex)
        {
            _logger.LogError(ex, "Failed to send email to {To}", message.To);
            return EmailResult.FailureResult(ex.Message, "SMTP_ERROR");
        }
    }

    public async Task<IEnumerable<EmailResult>> SendBatchEmailsAsync(
        IEnumerable<EmailMessage> messages,
        CancellationToken cancellationToken = default)
    {
        var results = new List<EmailResult>();

        using var smtp = new SmtpClient();
        await ConnectAsync(smtp, cancellationToken);

        foreach (var message in messages)
        {
            try
            {
                var email = CreateMimeMessage(message);
                var response = await smtp.SendAsync(email, cancellationToken);
                results.Add(EmailResult.SuccessResult(response));
            }
            catch (Exception ex)
            {
                _logger.LogError(ex, "Failed to send batch email to {To}", message.To);
                results.Add(EmailResult.FailureResult(ex.Message, "SMTP_ERROR"));
            }
        }

        await smtp.DisconnectAsync(true, cancellationToken);
        return results;
    }

    public async Task<EmailResult> SendTemplatedEmailAsync(
        TemplatedEmailMessage message,
        CancellationToken cancellationToken = default)
    {
        try
        {
            // Process template
            var processedBody = ProcessTemplate(message.TemplateName, message.TemplateData);
            message.Body = processedBody;
            message.IsHtml = true;

            return await SendEmailAsync(message, cancellationToken);
        }
        catch (Exception ex)
        {
            _logger.LogError(ex, "Failed to send templated email using template {Template}", message.TemplateName);
            return EmailResult.FailureResult(ex.Message, "TEMPLATE_ERROR");
        }
    }

    public Task<string> QueueEmailAsync(EmailMessage message, CancellationToken cancellationToken = default)
    {
        // Implementation would integrate with a message queue (e.g., Azure Service Bus, RabbitMQ)
        var emailId = Guid.NewGuid().ToString();
        _logger.LogInformation("Email queued with ID {EmailId} to {To}", emailId, message.To);
        return Task.FromResult(emailId);
    }

    public Task<EmailStatus> GetEmailStatusAsync(string emailId, CancellationToken cancellationToken = default)
    {
        // Implementation would check status from queue/tracking system
        return Task.FromResult(new EmailStatus
        {
            EmailId = emailId,
            Status = EmailStatusType.Sent
        });
    }

    private MimeMessage CreateMimeMessage(EmailMessage message)
    {
        var email = new MimeMessage();

        email.From.Add(new MailboxAddress(
            message.FromName ?? _settings.FromName,
            message.FromAddress ?? _settings.FromAddress));

        email.To.Add(MailboxAddress.Parse(message.To));

        if (message.Cc?.Any() == true)
        {
            foreach (var cc in message.Cc)
            {
                email.Cc.Add(MailboxAddress.Parse(cc));
            }
        }

        if (message.Bcc?.Any() == true)
        {
            foreach (var bcc in message.Bcc)
            {
                email.Bcc.Add(MailboxAddress.Parse(bcc));
            }
        }

        if (!string.IsNullOrEmpty(message.ReplyTo))
        {
            email.ReplyTo.Add(MailboxAddress.Parse(message.ReplyTo));
        }

        email.Subject = message.Subject;

        var builder = new BodyBuilder();

        if (message.IsHtml)
        {
            builder.HtmlBody = message.Body;
        }
        else
        {
            builder.TextBody = message.Body;
        }

        // Add attachments
        if (message.Attachments?.Any() == true)
        {
            foreach (var attachment in message.Attachments)
            {
                if (attachment.IsInline && !string.IsNullOrEmpty(attachment.ContentId))
                {
                    var linkedResource = builder.LinkedResources.Add(
                        attachment.FileName,
                        attachment.Content,
                        ContentType.Parse(attachment.ContentType));
                    linkedResource.ContentId = attachment.ContentId;
                }
                else
                {
                    builder.Attachments.Add(
                        attachment.FileName,
                        attachment.Content,
                        ContentType.Parse(attachment.ContentType));
                }
            }
        }

        email.Body = builder.ToMessageBody();

        // Set priority
        email.Priority = message.Priority switch
        {
            EmailPriority.High => MessagePriority.Urgent,
            EmailPriority.Low => MessagePriority.NonUrgent,
            _ => MessagePriority.Normal
        };

        return email;
    }

    private async Task ConnectAsync(SmtpClient smtp, CancellationToken cancellationToken)
    {
        var secureSocketOptions = _settings.UseSsl
            ? SecureSocketOptions.StartTls
            : SecureSocketOptions.Auto;

        await smtp.ConnectAsync(_settings.SmtpServer, _settings.SmtpPort, secureSocketOptions, cancellationToken);

        if (!string.IsNullOrEmpty(_settings.SmtpUsername))
        {
            await smtp.AuthenticateAsync(_settings.SmtpUsername, _settings.SmtpPassword, cancellationToken);
        }
    }

    private string ProcessTemplate(string templateName, Dictionary<string, object> data)
    {
        // Simple placeholder replacement - in production, use a template engine like Scriban or RazorLight
        var template = GetTemplate(templateName);

        foreach (var kvp in data)
        {
            template = template.Replace($"{{{{{kvp.Key}}}}}", kvp.Value?.ToString() ?? string.Empty);
        }

        return template;
    }

    private string GetTemplate(string templateName)
    {
        // In production, load from file system, database, or embedded resources
        return templateName switch
        {
            "WelcomeEmail" => "<h1>Welcome, {{UserName}}!</h1><p>Thank you for joining Greyboard.</p>",
            "PasswordReset" => "<h1>Password Reset</h1><p>Click <a href='{{ResetLink}}'>here</a> to reset your password.</p>",
            "AssignmentNotification" => "<h1>New Assignment: {{AssignmentTitle}}</h1><p>Due: {{DueDate}}</p>",
            _ => throw new InvalidOperationException($"Template '{templateName}' not found.")
        };
    }
}

/// <summary>
/// Email settings configuration
/// </summary>
public class EmailSettings
{
    public string SmtpServer { get; set; } = string.Empty;
    public int SmtpPort { get; set; } = 587;
    public string SmtpUsername { get; set; } = string.Empty;
    public string SmtpPassword { get; set; } = string.Empty;
    public bool UseSsl { get; set; } = true;
    public string FromAddress { get; set; } = string.Empty;
    public string FromName { get; set; } = "Greyboard LMS";
}