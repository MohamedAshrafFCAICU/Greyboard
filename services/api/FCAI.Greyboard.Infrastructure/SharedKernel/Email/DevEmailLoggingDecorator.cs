using FCAI.Greyboard.Application.Abstraction.SharedKernel.Services;
using Greyboard.Domain.Entities.Notifications.Enums;
using Microsoft.Extensions.Logging;

namespace Greyboard.Infrastructure.SharedKernel.Email;

/// <summary>
/// Development-only decorator for <see cref="IEmailService"/> that emits OTPs,
/// verification codes, and action links to the application logger before delegating
/// to the real email service. Registered exclusively when <c>IsDevelopment()</c> is true.
/// </summary>
public sealed class DevEmailLoggingDecorator : IEmailService
{
    private static readonly string[] LinkKeys = ["ConfirmationLink", "ResetLink", "VerificationLink", "Link", "Url"];
    private static readonly string[] CodeKeys = ["Code", "Otp", "OTP", "VerificationCode", "ResetCode", "Token"];
    private static readonly string[] QueryCodeParams = ["code", "otp", "token"];

    private readonly IEmailService _inner;
    private readonly ILogger<DevEmailLoggingDecorator> _logger;

    public DevEmailLoggingDecorator(
        IEmailService inner,
        ILogger<DevEmailLoggingDecorator> logger)
    {
        _inner = inner;
        _logger = logger;
    }

    public Task<EmailResult> SendEmailAsync(
        EmailMessage message,
        CancellationToken cancellationToken = default)
    {
        TryLogDirectEmail("Direct", message);
        return _inner.SendEmailAsync(message, cancellationToken);
    }

    public Task<IEnumerable<EmailResult>> SendBatchEmailsAsync(
        IEnumerable<EmailMessage> messages,
        CancellationToken cancellationToken = default)
    {
        return _inner.SendBatchEmailsAsync(messages, cancellationToken);
    }

    public Task<EmailResult> SendTemplatedEmailAsync(
        TemplatedEmailMessage message,
        CancellationToken cancellationToken = default)
    {
        TryLogTemplatedEmail(message);
        return _inner.SendTemplatedEmailAsync(message, cancellationToken);
    }

    public Task<string> QueueEmailAsync(
        EmailMessage message,
        CancellationToken cancellationToken = default)
    {
        TryLogDirectEmail("Queued", message);
        return _inner.QueueEmailAsync(message, cancellationToken);
    }

    public Task<EmailStatus> GetEmailStatusAsync(
        string emailId,
        CancellationToken cancellationToken = default)
    {
        return _inner.GetEmailStatusAsync(emailId, cancellationToken);
    }

    private void TryLogTemplatedEmail(TemplatedEmailMessage message)
    {
        try
        {
            var data = message.TemplateData;
            var link = FindFirstValue(data, LinkKeys);
            var code = FindFirstValue(data, CodeKeys) ?? ExtractCodeFromLink(link);

            var isAuthEmail =
                message.TemplateType is EmailTemplateType.EmailConfirmation
                    or EmailTemplateType.PasswordReset
                    or EmailTemplateType.EmailChange
                || !string.IsNullOrEmpty(code)
                || !string.IsNullOrEmpty(link);

            if (isAuthEmail)
            {
                _logger.LogInformation(
                    "[DEV-OTP] Type={TemplateType} | To={To} | Code={Code} | Link={Link}",
                    message.TemplateType,
                    Sanitize(message.To),
                    Sanitize(code) ?? "-",
                    Sanitize(link) ?? "-");
            }
            else
            {
                _logger.LogInformation(
                    "[DEV-EMAIL] Type={TemplateType} | To={To} | Subject={Subject}",
                    message.TemplateType,
                    Sanitize(message.To),
                    Sanitize(message.Subject) ?? "(template)");
            }
        }
        catch
        {
            // Never let dev log formatting interfere with email delivery
        }
    }

    private void TryLogDirectEmail(string kind, EmailMessage message)
    {
        try
        {
            _logger.LogInformation(
                "[DEV-EMAIL] Type={Kind} | To={To} | Subject={Subject}",
                kind,
                Sanitize(message.To),
                Sanitize(message.Subject) ?? "-");
        }
        catch
        {
            // Never let dev log formatting interfere with email delivery
        }
    }

    private static string? FindFirstValue(Dictionary<string, object>? data, string[] keys)
    {
        if (data is null || data.Count == 0)
            return null;

        foreach (var key in keys)
        {
            foreach (var kvp in data)
            {
                if (string.Equals(kvp.Key, key, StringComparison.OrdinalIgnoreCase))
                {
                    var val = kvp.Value?.ToString();
                    if (!string.IsNullOrWhiteSpace(val))
                        return val;
                }
            }
        }

        return null;
    }

    private static string? ExtractCodeFromLink(string? link)
    {
        if (string.IsNullOrWhiteSpace(link) || !Uri.TryCreate(link, UriKind.Absolute, out var uri))
            return null;

        var query = uri.Query.TrimStart('?');
        if (string.IsNullOrEmpty(query))
            return null;

        foreach (var segment in query.Split('&', StringSplitOptions.RemoveEmptyEntries))
        {
            var idx = segment.IndexOf('=');
            if (idx <= 0)
                continue;

            var paramName = Uri.UnescapeDataString(segment[..idx]);
            if (QueryCodeParams.Any(p => string.Equals(p, paramName, StringComparison.OrdinalIgnoreCase)))
            {
                var value = Uri.UnescapeDataString(segment[(idx + 1)..]);
                if (!string.IsNullOrWhiteSpace(value))
                    return value;
            }
        }

        return null;
    }

    private static string? Sanitize(string? value)
    {
        if (string.IsNullOrWhiteSpace(value))
            return null;

        return value.Replace("\r", "").Replace("\n", " ").Trim();
    }
}
