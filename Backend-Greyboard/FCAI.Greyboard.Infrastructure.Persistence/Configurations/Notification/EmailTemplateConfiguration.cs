using Greyboard.Domain.Entities.Notifications;
using Greyboard.Domain.Entities.Notifications.Enums;
using Greyboard.Infrastructure.Persistence.Configurations;
using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;

namespace FCAI.Greyboard.Infrastructure.Persistence.Configurations.Notification;

public class EmailTemplateConfiguration : BaseEntityConfiguration<EmailTemplate>
{
    protected override void ConfigureEntity(EntityTypeBuilder<EmailTemplate> builder)
    {
        builder.ToTable("EmailTemplates");

        builder.Property(e => e.Type)
            .IsRequired()
            .HasConversion<int>();

        builder.HasIndex(e => e.Type)
            .IsUnique();

        builder.Property(e => e.Subject)
            .IsRequired()
            .HasMaxLength(500);

        builder.Property(e => e.HtmlBody)
            .IsRequired()
            .HasColumnType("nvarchar(max)");

        SeedTemplates(builder);
    }

    private static void SeedTemplates(EntityTypeBuilder<EmailTemplate> builder)
    {
        var seedDate = new DateTime(2026, 1, 1, 0, 0, 0, DateTimeKind.Utc);

        builder.HasData(
            new
            {
                Id = (int)EmailTemplateType.WelcomeEmail,
                Type = EmailTemplateType.WelcomeEmail,
                Subject = "Welcome to Greyboard LMS!",
                HtmlBody = @"
<div style='font-family: Arial, sans-serif; max-width: 600px; margin: 0 auto; background-color: #ffffff;'>
    <div style='text-align: center; padding: 20px; background-color: #1a1a2e;'>
        <img src='{{AppCoverUrl}}' alt='Greyboard LMS' style='max-width: 200px; height: auto;' />
    </div>
    <div style='padding: 30px;'>
        <h1 style='color: #1a1a2e; margin-bottom: 20px;'>Welcome, {{UserName}}!</h1>
        <p style='color: #333; font-size: 16px; line-height: 1.6;'>Thank you for joining Greyboard LMS. We're excited to have you on board.</p>
        <p style='color: #333; font-size: 16px; line-height: 1.6;'>Start exploring your courses and learning materials today.</p>
    </div>
    <div style='text-align: center; padding: 20px; background-color: #f5f5f5; color: #888; font-size: 12px;'>
        <p>&copy; 2026 Greyboard LMS. All rights reserved.</p>
    </div>
</div>",
                CreatedBy = "System",
                CreatedOn = seedDate,
                IsDeleted = false
            },
            new
            {
                Id = (int)EmailTemplateType.EmailConfirmation,
                Type = EmailTemplateType.EmailConfirmation,
                Subject = "Confirm your Greyboard account",
                HtmlBody = @"
<div style='font-family: Arial, sans-serif; max-width: 600px; margin: 0 auto; background-color: #ffffff;'>
    <div style='text-align: center; padding: 20px; background-color: #1a1a2e;'>
        <img src='{{AppCoverUrl}}' alt='Greyboard LMS' style='max-width: 200px; height: auto;' />
    </div>
    <div style='padding: 30px;'>
        <h1 style='color: #1a1a2e; margin-bottom: 20px;'>Confirm Your Email</h1>
        <p style='color: #333; font-size: 16px; line-height: 1.6;'>Hi {{UserName}},</p>
        <p style='color: #333; font-size: 16px; line-height: 1.6;'>Thank you for registering with Greyboard LMS. Please click the button below to confirm your email address.</p>
        <div style='text-align: center; margin: 30px 0;'>
            <a href='{{ConfirmationLink}}' style='background-color: #4CAF50; color: white; padding: 14px 28px; text-decoration: none; border-radius: 6px; font-size: 16px; font-weight: bold;'>Confirm Email</a>
        </div>
        <p style='color: #888; font-size: 14px;'>If you did not create an account, please ignore this email.</p>
        <p style='color: #888; font-size: 12px;'>If the button doesn't work, copy and paste this link: {{ConfirmationLink}}</p>
    </div>
    <div style='text-align: center; padding: 20px; background-color: #f5f5f5; color: #888; font-size: 12px;'>
        <p>&copy; 2026 Greyboard LMS. All rights reserved.</p>
    </div>
</div>",
                CreatedBy = "System",
                CreatedOn = seedDate,
                IsDeleted = false
            },
            new
            {
                Id = (int)EmailTemplateType.PasswordReset,
                Type = EmailTemplateType.PasswordReset,
                Subject = "Reset your Greyboard password",
                HtmlBody = @"
<div style='font-family: Arial, sans-serif; max-width: 600px; margin: 0 auto; background-color: #ffffff;'>
    <div style='text-align: center; padding: 20px; background-color: #1a1a2e;'>
        <img src='{{AppCoverUrl}}' alt='Greyboard LMS' style='max-width: 200px; height: auto;' />
    </div>
    <div style='padding: 30px;'>
        <h1 style='color: #1a1a2e; margin-bottom: 20px;'>Password Reset</h1>
        <p style='color: #333; font-size: 16px; line-height: 1.6;'>We received a request to reset the password for your Greyboard account.</p>
        <div style='text-align: center; margin: 30px 0;'>
            <a href='{{ResetLink}}' style='background-color: #e74c3c; color: white; padding: 14px 28px; text-decoration: none; border-radius: 6px; font-size: 16px; font-weight: bold;'>Reset Password</a>
        </div>
        <p style='color: #888; font-size: 14px;'>If you did not request a password reset, please ignore this email.</p>
        <p style='color: #888; font-size: 12px;'>This link will expire in 24 hours.</p>
    </div>
    <div style='text-align: center; padding: 20px; background-color: #f5f5f5; color: #888; font-size: 12px;'>
        <p>&copy; 2026 Greyboard LMS. All rights reserved.</p>
    </div>
</div>",
                CreatedBy = "System",
                CreatedOn = seedDate,
                IsDeleted = false
            },
            new
            {
                Id = (int)EmailTemplateType.AssignmentNotification,
                Type = EmailTemplateType.AssignmentNotification,
                Subject = "New Assignment: {{AssignmentTitle}}",
                HtmlBody = @"
<div style='font-family: Arial, sans-serif; max-width: 600px; margin: 0 auto; background-color: #ffffff;'>
    <div style='text-align: center; padding: 20px; background-color: #1a1a2e;'>
        <img src='{{AppCoverUrl}}' alt='Greyboard LMS' style='max-width: 200px; height: auto;' />
    </div>
    <div style='padding: 30px;'>
        <h1 style='color: #1a1a2e; margin-bottom: 20px;'>New Assignment</h1>
        <p style='color: #333; font-size: 16px; line-height: 1.6;'>A new assignment has been posted:</p>
        <div style='background-color: #f9f9f9; padding: 20px; border-radius: 8px; border-left: 4px solid #3498db; margin: 20px 0;'>
            <h2 style='color: #1a1a2e; margin: 0 0 10px 0;'>{{AssignmentTitle}}</h2>
            <p style='color: #666; margin: 0;'><strong>Due Date:</strong> {{DueDate}}</p>
        </div>
        <p style='color: #333; font-size: 16px; line-height: 1.6;'>Log in to your Greyboard account to view the full details.</p>
    </div>
    <div style='text-align: center; padding: 20px; background-color: #f5f5f5; color: #888; font-size: 12px;'>
        <p>&copy; 2026 Greyboard LMS. All rights reserved.</p>
    </div>
</div>",
                CreatedBy = "System",
                CreatedOn = seedDate,
                IsDeleted = false
            }
        );
    }
}
