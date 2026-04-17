using FCAI.Greyboard.Application.Abstraction.SharedKernel.Services;
using Greyboard.Domain.Entities.Notifications;
using Greyboard.Domain.Entities.Notifications.Enums;
using Greyboard.Domain.SharedKernel.Interfaces;
using MailKit.Net.Smtp;
using MailKit.Security;
using Microsoft.Extensions.Logging;
using Microsoft.Extensions.Options;
using MimeKit;

namespace Greyboard.Infrastructure.SharedKernel.Email;

public class EmailService : IEmailService
{
    private readonly EmailSettings _settings;
    private readonly ILogger<EmailService> _logger;
    private readonly ILoggingService _loggingService;
    private readonly IUnitOfWork _unitOfWork;

    public EmailService(
        IOptions<EmailSettings> settings,
        ILogger<EmailService> logger,
        ILoggingService loggingService,
        IUnitOfWork unitOfWork)
    {
        _settings = settings.Value;
        _logger = logger;
        _loggingService = loggingService;
        _unitOfWork = unitOfWork;
    }

    public async Task<EmailResult> SendEmailAsync(
        EmailMessage message,
        CancellationToken cancellationToken = default)
    {
        using var smtp = new SmtpClient();

        try
        {
            var email = CreateMimeMessage(message);

            await ConnectAsync(smtp, cancellationToken);

            var response = await smtp.SendAsync(email, cancellationToken);

            _loggingService.LogAudit(
                "EmailSent",
                "System",
                "Email",
                message.To,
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
        finally
        {
            if (smtp.IsConnected)
            {
                await smtp.DisconnectAsync(true, cancellationToken);
            }
        }
    }

    public async Task<IEnumerable<EmailResult>> SendBatchEmailsAsync(
        IEnumerable<EmailMessage> messages,
        CancellationToken cancellationToken = default)
    {
        var results = new List<EmailResult>();

        using var smtp = new SmtpClient();

        try
        {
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
        }
        finally
        {
            if (smtp.IsConnected)
            {
                await smtp.DisconnectAsync(true, cancellationToken);
            }
        }

        return results;
    }

    public async Task<EmailResult> SendTemplatedEmailAsync(
        TemplatedEmailMessage message,
        CancellationToken cancellationToken = default)
    {
        try
        {
            var template = await GetTemplateAsync(message.TemplateType, cancellationToken);

            InjectBrandingData(message.TemplateData);

            var processedBody = ProcessTemplate(template.HtmlBody, message.TemplateData);
            var processedSubject = ProcessTemplate(template.Subject, message.TemplateData);

            message.Body = processedBody;
            message.Subject = string.IsNullOrEmpty(message.Subject)
                ? processedSubject
                : message.Subject;

            message.IsHtml = true;

            return await SendEmailAsync(message, cancellationToken);
        }
        catch (Exception ex)
        {
            _logger.LogError(ex,
                "Failed to send templated email using template {TemplateType}",
                message.TemplateType);

            return EmailResult.FailureResult(ex.Message, "TEMPLATE_ERROR");
        }
    }

    public Task<string> QueueEmailAsync(
        EmailMessage message,
        CancellationToken cancellationToken = default)
    {
        var emailId = Guid.NewGuid().ToString();

        _logger.LogInformation("Email queued with ID {EmailId} to {To}", emailId, message.To);

        return Task.FromResult(emailId);
    }

    public Task<EmailStatus> GetEmailStatusAsync(
        string emailId,
        CancellationToken cancellationToken = default)
    {
        return Task.FromResult(new EmailStatus
        {
            EmailId = emailId,
            Status = EmailStatusType.Sent
        });
    }

    private async Task ConnectAsync(SmtpClient smtp, CancellationToken cancellationToken)
    {
        var secureSocketOptions =
            Enum.TryParse<SecureSocketOptions>(_settings.SecureSocketOptions, true, out var parsed)
                ? parsed
                : SecureSocketOptions.StartTls;

        await smtp.ConnectAsync(
            _settings.SmtpServer,
            _settings.SmtpPort,
            secureSocketOptions,
            cancellationToken);

        await smtp.AuthenticateAsync(
            _settings.SmtpUsername,
            _settings.SmtpPassword,
            cancellationToken);
    }

    private async Task<EmailTemplate> GetTemplateAsync(
        EmailTemplateType templateType,
        CancellationToken cancellationToken)
    {
        var repository = _unitOfWork.Repository<EmailTemplate, int>();

        var template = await repository.GetFirstOrDefaultAsync(
            t => t.Type == templateType,
            cancellationToken);

        if (template is null)
        {
            _logger.LogError("Email template not found for type {TemplateType}", templateType);
            throw new InvalidOperationException(
                $"Email template '{templateType}' not found in the database.");
        }

        return template;
    }

    private void InjectBrandingData(Dictionary<string, object> templateData)
    {
        if (!templateData.ContainsKey("AppCoverUrl") &&
            !string.IsNullOrEmpty(_settings.BrandingBaseUrl))
        {
            templateData["AppCoverUrl"] = $"{_settings.BrandingBaseUrl}/cover.png";
        }
    }

    private static string ProcessTemplate(
    string template,
    Dictionary<string, object> data)
    {
        if (string.IsNullOrEmpty(template))
            return string.Empty;

        foreach (var kvp in data)
        {
            template = template.Replace(
                $"{{{{{kvp.Key}}}}}",
                kvp.Value?.ToString() ?? string.Empty);
        }

        return template;
    }

    private MimeMessage CreateMimeMessage(EmailMessage message)
    {
        var email = new MimeMessage();

        // FIX: Gmail requires authenticated sender only
        email.From.Add(new MailboxAddress(
            message.FromName ?? _settings.FromName,
            _settings.SmtpUsername));

        email.To.Add(MailboxAddress.Parse(message.To));

        if (message.Cc?.Any() == true)
        {
            foreach (var cc in message.Cc)
                email.Cc.Add(MailboxAddress.Parse(cc));
        }

        if (message.Bcc?.Any() == true)
        {
            foreach (var bcc in message.Bcc)
                email.Bcc.Add(MailboxAddress.Parse(bcc));
        }

        if (!string.IsNullOrEmpty(message.ReplyTo))
        {
            email.ReplyTo.Add(MailboxAddress.Parse(message.ReplyTo));
        }

        email.Subject = message.Subject;

        var builder = new BodyBuilder();

        if (message.IsHtml)
            builder.HtmlBody = message.Body;
        else
            builder.TextBody = message.Body;

        if (message.Attachments?.Any() == true)
        {
            foreach (var attachment in message.Attachments)
            {
                if (attachment.IsInline && !string.IsNullOrEmpty(attachment.ContentId))
                {
                    var resource = builder.LinkedResources.Add(
                        attachment.FileName,
                        attachment.Content,
                        ContentType.Parse(attachment.ContentType));

                    resource.ContentId = attachment.ContentId;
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

        email.Priority = message.Priority switch
        {
            EmailPriority.High => MessagePriority.Urgent,
            EmailPriority.Low => MessagePriority.NonUrgent,
            _ => MessagePriority.Normal
        };

        return email;
    }
}

public class EmailSettings
{
    public string SmtpServer { get; set; } = "smtp.gmail.com";
    public int SmtpPort { get; set; } = 587;
    public string SmtpUsername { get; set; } = string.Empty;
    public string SmtpPassword { get; set; } = string.Empty;
    public string SecureSocketOptions { get; set; } = "StartTls";
    public string FromAddress { get; set; } = string.Empty;
    public string FromName { get; set; } = "Greyboard LMS";
    public string BrandingBaseUrl { get; set; } = string.Empty;
    public string ClientBaseUrl { get; set; } = string.Empty;
    public int ConfirmationTokenExpirationHours { get; set; } = 24;
}