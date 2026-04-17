using Greyboard.Domain.Entities.Notifications.Enums;
using Greyboard.Domain.SharedKernel.Base;

namespace Greyboard.Domain.Entities.Notifications;

public class EmailTemplate : Entity<int>
{
    protected EmailTemplate() { }

    public EmailTemplate(EmailTemplateType type, string subject, string htmlBody)
    {
        Type = type;
        Subject = subject;
        HtmlBody = htmlBody;
    }

    public EmailTemplateType Type { get; private set; }

    public string Subject { get; set; } = string.Empty;

    public string HtmlBody { get; set; } = string.Empty;
}
