using Microsoft.EntityFrameworkCore.Migrations;

#nullable disable

namespace FCAI.Greyboard.Infrastructure.Persistence.Migrations
{
    /// <inheritdoc />
    public partial class AddNewEmailToVerificationToken : Migration
    {
        /// <inheritdoc />
        protected override void Up(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.AddColumn<string>(
                name: "NewEmail",
                table: "EmailVerificationTokens",
                type: "nvarchar(256)",
                maxLength: 256,
                nullable: true);

            migrationBuilder.UpdateData(
                table: "EmailTemplates",
                keyColumn: "Id",
                keyValue: 1,
                column: "HtmlBody",
                value: "\r\n<div style='font-family: Arial, sans-serif; max-width: 600px; margin: 0 auto; background-color: #ffffff;'>\r\n    <div style='text-align: center; padding: 20px; background-color: #1a1a2e;'>\r\n        <img src='{{AppCoverUrl}}' alt='Greyboard LMS' style='max-width: 200px; height: auto;' />\r\n    </div>\r\n    <div style='padding: 30px;'>\r\n        <h1 style='color: #1a1a2e; margin-bottom: 20px;'>Welcome, {{UserName}}!</h1>\r\n        <p style='color: #333; font-size: 16px; line-height: 1.6;'>Thank you for joining Greyboard LMS. We're excited to have you on board.</p>\r\n        <p style='color: #333; font-size: 16px; line-height: 1.6;'>Start exploring your courses and learning materials today.</p>\r\n    </div>\r\n    <div style='text-align: center; padding: 20px; background-color: #f5f5f5; color: #888; font-size: 12px;'>\r\n        <p>&copy; 2026 Greyboard LMS. All rights reserved.</p>\r\n    </div>\r\n</div>");

            migrationBuilder.UpdateData(
                table: "EmailTemplates",
                keyColumn: "Id",
                keyValue: 2,
                column: "HtmlBody",
                value: "\r\n<div style='font-family: Arial, sans-serif; max-width: 600px; margin: 0 auto; background-color: #ffffff;'>\r\n    <div style='text-align: center; padding: 20px; background-color: #1a1a2e;'>\r\n        <img src='{{AppCoverUrl}}' alt='Greyboard LMS' style='max-width: 200px; height: auto;' />\r\n    </div>\r\n    <div style='padding: 30px;'>\r\n        <h1 style='color: #1a1a2e; margin-bottom: 20px;'>Confirm Your Email</h1>\r\n        <p style='color: #333; font-size: 16px; line-height: 1.6;'>Hi {{UserName}},</p>\r\n        <p style='color: #333; font-size: 16px; line-height: 1.6;'>Thank you for registering with Greyboard LMS. Please click the button below to confirm your email address.</p>\r\n        <div style='text-align: center; margin: 30px 0;'>\r\n            <a href='{{ConfirmationLink}}' style='background-color: #4CAF50; color: white; padding: 14px 28px; text-decoration: none; border-radius: 6px; font-size: 16px; font-weight: bold;'>Confirm Email</a>\r\n        </div>\r\n        <p style='color: #888; font-size: 14px;'>If you did not create an account, please ignore this email.</p>\r\n        <p style='color: #888; font-size: 12px;'>If the button doesn't work, copy and paste this link: {{ConfirmationLink}}</p>\r\n    </div>\r\n    <div style='text-align: center; padding: 20px; background-color: #f5f5f5; color: #888; font-size: 12px;'>\r\n        <p>&copy; 2026 Greyboard LMS. All rights reserved.</p>\r\n    </div>\r\n</div>");

            migrationBuilder.UpdateData(
                table: "EmailTemplates",
                keyColumn: "Id",
                keyValue: 3,
                column: "HtmlBody",
                value: "\r\n<div style='font-family: Arial, sans-serif; max-width: 600px; margin: 0 auto; background-color: #ffffff;'>\r\n    <div style='text-align: center; padding: 20px; background-color: #1a1a2e;'>\r\n        <img src='{{AppCoverUrl}}' alt='Greyboard LMS' style='max-width: 200px; height: auto;' />\r\n    </div>\r\n    <div style='padding: 30px;'>\r\n        <h1 style='color: #1a1a2e; margin-bottom: 20px;'>Password Reset</h1>\r\n        <p style='color: #333; font-size: 16px; line-height: 1.6;'>We received a request to reset the password for your Greyboard account.</p>\r\n        <div style='text-align: center; margin: 30px 0;'>\r\n            <a href='{{ResetLink}}' style='background-color: #e74c3c; color: white; padding: 14px 28px; text-decoration: none; border-radius: 6px; font-size: 16px; font-weight: bold;'>Reset Password</a>\r\n        </div>\r\n        <p style='color: #888; font-size: 14px;'>If you did not request a password reset, please ignore this email.</p>\r\n        <p style='color: #888; font-size: 12px;'>This link will expire in 24 hours.</p>\r\n    </div>\r\n    <div style='text-align: center; padding: 20px; background-color: #f5f5f5; color: #888; font-size: 12px;'>\r\n        <p>&copy; 2026 Greyboard LMS. All rights reserved.</p>\r\n    </div>\r\n</div>");

            migrationBuilder.UpdateData(
                table: "EmailTemplates",
                keyColumn: "Id",
                keyValue: 4,
                column: "HtmlBody",
                value: "\r\n<div style='font-family: Arial, sans-serif; max-width: 600px; margin: 0 auto; background-color: #ffffff;'>\r\n    <div style='text-align: center; padding: 20px; background-color: #1a1a2e;'>\r\n        <img src='{{AppCoverUrl}}' alt='Greyboard LMS' style='max-width: 200px; height: auto;' />\r\n    </div>\r\n    <div style='padding: 30px;'>\r\n        <h1 style='color: #1a1a2e; margin-bottom: 20px;'>New Assignment</h1>\r\n        <p style='color: #333; font-size: 16px; line-height: 1.6;'>A new assignment has been posted:</p>\r\n        <div style='background-color: #f9f9f9; padding: 20px; border-radius: 8px; border-left: 4px solid #3498db; margin: 20px 0;'>\r\n            <h2 style='color: #1a1a2e; margin: 0 0 10px 0;'>{{AssignmentTitle}}</h2>\r\n            <p style='color: #666; margin: 0;'><strong>Due Date:</strong> {{DueDate}}</p>\r\n        </div>\r\n        <p style='color: #333; font-size: 16px; line-height: 1.6;'>Log in to your Greyboard account to view the full details.</p>\r\n    </div>\r\n    <div style='text-align: center; padding: 20px; background-color: #f5f5f5; color: #888; font-size: 12px;'>\r\n        <p>&copy; 2026 Greyboard LMS. All rights reserved.</p>\r\n    </div>\r\n</div>");
        }

        /// <inheritdoc />
        protected override void Down(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.DropColumn(
                name: "NewEmail",
                table: "EmailVerificationTokens");

            migrationBuilder.UpdateData(
                table: "EmailTemplates",
                keyColumn: "Id",
                keyValue: 1,
                column: "HtmlBody",
                value: "\n<div style='font-family: Arial, sans-serif; max-width: 600px; margin: 0 auto; background-color: #ffffff;'>\n    <div style='text-align: center; padding: 20px; background-color: #1a1a2e;'>\n        <img src='{{AppCoverUrl}}' alt='Greyboard LMS' style='max-width: 200px; height: auto;' />\n    </div>\n    <div style='padding: 30px;'>\n        <h1 style='color: #1a1a2e; margin-bottom: 20px;'>Welcome, {{UserName}}!</h1>\n        <p style='color: #333; font-size: 16px; line-height: 1.6;'>Thank you for joining Greyboard LMS. We're excited to have you on board.</p>\n        <p style='color: #333; font-size: 16px; line-height: 1.6;'>Start exploring your courses and learning materials today.</p>\n    </div>\n    <div style='text-align: center; padding: 20px; background-color: #f5f5f5; color: #888; font-size: 12px;'>\n        <p>&copy; 2026 Greyboard LMS. All rights reserved.</p>\n    </div>\n</div>");

            migrationBuilder.UpdateData(
                table: "EmailTemplates",
                keyColumn: "Id",
                keyValue: 2,
                column: "HtmlBody",
                value: "\n<div style='font-family: Arial, sans-serif; max-width: 600px; margin: 0 auto; background-color: #ffffff;'>\n    <div style='text-align: center; padding: 20px; background-color: #1a1a2e;'>\n        <img src='{{AppCoverUrl}}' alt='Greyboard LMS' style='max-width: 200px; height: auto;' />\n    </div>\n    <div style='padding: 30px;'>\n        <h1 style='color: #1a1a2e; margin-bottom: 20px;'>Confirm Your Email</h1>\n        <p style='color: #333; font-size: 16px; line-height: 1.6;'>Hi {{UserName}},</p>\n        <p style='color: #333; font-size: 16px; line-height: 1.6;'>Thank you for registering with Greyboard LMS. Please click the button below to confirm your email address.</p>\n        <div style='text-align: center; margin: 30px 0;'>\n            <a href='{{ConfirmationLink}}' style='background-color: #4CAF50; color: white; padding: 14px 28px; text-decoration: none; border-radius: 6px; font-size: 16px; font-weight: bold;'>Confirm Email</a>\n        </div>\n        <p style='color: #888; font-size: 14px;'>If you did not create an account, please ignore this email.</p>\n        <p style='color: #888; font-size: 12px;'>If the button doesn't work, copy and paste this link: {{ConfirmationLink}}</p>\n    </div>\n    <div style='text-align: center; padding: 20px; background-color: #f5f5f5; color: #888; font-size: 12px;'>\n        <p>&copy; 2026 Greyboard LMS. All rights reserved.</p>\n    </div>\n</div>");

            migrationBuilder.UpdateData(
                table: "EmailTemplates",
                keyColumn: "Id",
                keyValue: 3,
                column: "HtmlBody",
                value: "\n<div style='font-family: Arial, sans-serif; max-width: 600px; margin: 0 auto; background-color: #ffffff;'>\n    <div style='text-align: center; padding: 20px; background-color: #1a1a2e;'>\n        <img src='{{AppCoverUrl}}' alt='Greyboard LMS' style='max-width: 200px; height: auto;' />\n    </div>\n    <div style='padding: 30px;'>\n        <h1 style='color: #1a1a2e; margin-bottom: 20px;'>Password Reset</h1>\n        <p style='color: #333; font-size: 16px; line-height: 1.6;'>We received a request to reset the password for your Greyboard account.</p>\n        <div style='text-align: center; margin: 30px 0;'>\n            <a href='{{ResetLink}}' style='background-color: #e74c3c; color: white; padding: 14px 28px; text-decoration: none; border-radius: 6px; font-size: 16px; font-weight: bold;'>Reset Password</a>\n        </div>\n        <p style='color: #888; font-size: 14px;'>If you did not request a password reset, please ignore this email.</p>\n        <p style='color: #888; font-size: 12px;'>This link will expire in 24 hours.</p>\n    </div>\n    <div style='text-align: center; padding: 20px; background-color: #f5f5f5; color: #888; font-size: 12px;'>\n        <p>&copy; 2026 Greyboard LMS. All rights reserved.</p>\n    </div>\n</div>");

            migrationBuilder.UpdateData(
                table: "EmailTemplates",
                keyColumn: "Id",
                keyValue: 4,
                column: "HtmlBody",
                value: "\n<div style='font-family: Arial, sans-serif; max-width: 600px; margin: 0 auto; background-color: #ffffff;'>\n    <div style='text-align: center; padding: 20px; background-color: #1a1a2e;'>\n        <img src='{{AppCoverUrl}}' alt='Greyboard LMS' style='max-width: 200px; height: auto;' />\n    </div>\n    <div style='padding: 30px;'>\n        <h1 style='color: #1a1a2e; margin-bottom: 20px;'>New Assignment</h1>\n        <p style='color: #333; font-size: 16px; line-height: 1.6;'>A new assignment has been posted:</p>\n        <div style='background-color: #f9f9f9; padding: 20px; border-radius: 8px; border-left: 4px solid #3498db; margin: 20px 0;'>\n            <h2 style='color: #1a1a2e; margin: 0 0 10px 0;'>{{AssignmentTitle}}</h2>\n            <p style='color: #666; margin: 0;'><strong>Due Date:</strong> {{DueDate}}</p>\n        </div>\n        <p style='color: #333; font-size: 16px; line-height: 1.6;'>Log in to your Greyboard account to view the full details.</p>\n    </div>\n    <div style='text-align: center; padding: 20px; background-color: #f5f5f5; color: #888; font-size: 12px;'>\n        <p>&copy; 2026 Greyboard LMS. All rights reserved.</p>\n    </div>\n</div>");
        }
    }
}
