using System;
using Microsoft.EntityFrameworkCore.Migrations;

#nullable disable

#pragma warning disable CA1814 // Prefer jagged arrays over multidimensional

namespace FCAI.Greyboard.Infrastructure.Persistence.Migrations
{
    /// <inheritdoc />
    public partial class AddEmailTemplates : Migration
    {
        /// <inheritdoc />
        protected override void Up(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.CreateTable(
                name: "EmailTemplates",
                columns: table => new
                {
                    Id = table.Column<int>(type: "int", nullable: false)
                        .Annotation("SqlServer:Identity", "1, 1"),
                    Type = table.Column<int>(type: "int", nullable: false),
                    Subject = table.Column<string>(type: "nvarchar(500)", maxLength: 500, nullable: false),
                    HtmlBody = table.Column<string>(type: "nvarchar(max)", maxLength: 256, nullable: false),
                    CreatedBy = table.Column<string>(type: "nvarchar(256)", maxLength: 256, nullable: false),
                    CreatedOn = table.Column<DateTime>(type: "datetime2", nullable: false),
                    LastModifiedBy = table.Column<string>(type: "nvarchar(256)", maxLength: 256, nullable: true),
                    LastModifiedOn = table.Column<DateTime>(type: "datetime2", nullable: true),
                    IsDeleted = table.Column<bool>(type: "bit", nullable: false),
                    DeletedOn = table.Column<DateTime>(type: "datetime2", nullable: true),
                    DeletedBy = table.Column<string>(type: "nvarchar(256)", maxLength: 256, nullable: true),
                    RowVersion = table.Column<byte[]>(type: "rowversion", rowVersion: true, nullable: true)
                },
                constraints: table =>
                {
                    table.PrimaryKey("PK_EmailTemplates", x => x.Id);
                });

            migrationBuilder.InsertData(
                table: "EmailTemplates",
                columns: new[] { "Id", "CreatedBy", "CreatedOn", "DeletedBy", "DeletedOn", "HtmlBody", "IsDeleted", "LastModifiedBy", "LastModifiedOn", "Subject", "Type" },
                values: new object[,]
                {
                    { 1, "System", new DateTime(2026, 1, 1, 0, 0, 0, 0, DateTimeKind.Utc), null, null, "\n<div style='font-family: Arial, sans-serif; max-width: 600px; margin: 0 auto; background-color: #ffffff;'>\n    <div style='text-align: center; padding: 20px; background-color: #1a1a2e;'>\n        <img src='{{AppCoverUrl}}' alt='Greyboard LMS' style='max-width: 200px; height: auto;' />\n    </div>\n    <div style='padding: 30px;'>\n        <h1 style='color: #1a1a2e; margin-bottom: 20px;'>Welcome, {{UserName}}!</h1>\n        <p style='color: #333; font-size: 16px; line-height: 1.6;'>Thank you for joining Greyboard LMS. We're excited to have you on board.</p>\n        <p style='color: #333; font-size: 16px; line-height: 1.6;'>Start exploring your courses and learning materials today.</p>\n    </div>\n    <div style='text-align: center; padding: 20px; background-color: #f5f5f5; color: #888; font-size: 12px;'>\n        <p>&copy; 2026 Greyboard LMS. All rights reserved.</p>\n    </div>\n</div>", false, null, null, "Welcome to Greyboard LMS!", 1 },
                    { 2, "System", new DateTime(2026, 1, 1, 0, 0, 0, 0, DateTimeKind.Utc), null, null, "\n<div style='font-family: Arial, sans-serif; max-width: 600px; margin: 0 auto; background-color: #ffffff;'>\n    <div style='text-align: center; padding: 20px; background-color: #1a1a2e;'>\n        <img src='{{AppCoverUrl}}' alt='Greyboard LMS' style='max-width: 200px; height: auto;' />\n    </div>\n    <div style='padding: 30px;'>\n        <h1 style='color: #1a1a2e; margin-bottom: 20px;'>Confirm Your Email</h1>\n        <p style='color: #333; font-size: 16px; line-height: 1.6;'>Hi {{UserName}},</p>\n        <p style='color: #333; font-size: 16px; line-height: 1.6;'>Thank you for registering with Greyboard LMS. Please click the button below to confirm your email address.</p>\n        <div style='text-align: center; margin: 30px 0;'>\n            <a href='{{ConfirmationLink}}' style='background-color: #4CAF50; color: white; padding: 14px 28px; text-decoration: none; border-radius: 6px; font-size: 16px; font-weight: bold;'>Confirm Email</a>\n        </div>\n        <p style='color: #888; font-size: 14px;'>If you did not create an account, please ignore this email.</p>\n        <p style='color: #888; font-size: 12px;'>If the button doesn't work, copy and paste this link: {{ConfirmationLink}}</p>\n    </div>\n    <div style='text-align: center; padding: 20px; background-color: #f5f5f5; color: #888; font-size: 12px;'>\n        <p>&copy; 2026 Greyboard LMS. All rights reserved.</p>\n    </div>\n</div>", false, null, null, "Confirm your Greyboard account", 2 },
                    { 3, "System", new DateTime(2026, 1, 1, 0, 0, 0, 0, DateTimeKind.Utc), null, null, "\n<div style='font-family: Arial, sans-serif; max-width: 600px; margin: 0 auto; background-color: #ffffff;'>\n    <div style='text-align: center; padding: 20px; background-color: #1a1a2e;'>\n        <img src='{{AppCoverUrl}}' alt='Greyboard LMS' style='max-width: 200px; height: auto;' />\n    </div>\n    <div style='padding: 30px;'>\n        <h1 style='color: #1a1a2e; margin-bottom: 20px;'>Password Reset</h1>\n        <p style='color: #333; font-size: 16px; line-height: 1.6;'>We received a request to reset the password for your Greyboard account.</p>\n        <div style='text-align: center; margin: 30px 0;'>\n            <a href='{{ResetLink}}' style='background-color: #e74c3c; color: white; padding: 14px 28px; text-decoration: none; border-radius: 6px; font-size: 16px; font-weight: bold;'>Reset Password</a>\n        </div>\n        <p style='color: #888; font-size: 14px;'>If you did not request a password reset, please ignore this email.</p>\n        <p style='color: #888; font-size: 12px;'>This link will expire in 24 hours.</p>\n    </div>\n    <div style='text-align: center; padding: 20px; background-color: #f5f5f5; color: #888; font-size: 12px;'>\n        <p>&copy; 2026 Greyboard LMS. All rights reserved.</p>\n    </div>\n</div>", false, null, null, "Reset your Greyboard password", 3 },
                    { 4, "System", new DateTime(2026, 1, 1, 0, 0, 0, 0, DateTimeKind.Utc), null, null, "\n<div style='font-family: Arial, sans-serif; max-width: 600px; margin: 0 auto; background-color: #ffffff;'>\n    <div style='text-align: center; padding: 20px; background-color: #1a1a2e;'>\n        <img src='{{AppCoverUrl}}' alt='Greyboard LMS' style='max-width: 200px; height: auto;' />\n    </div>\n    <div style='padding: 30px;'>\n        <h1 style='color: #1a1a2e; margin-bottom: 20px;'>New Assignment</h1>\n        <p style='color: #333; font-size: 16px; line-height: 1.6;'>A new assignment has been posted:</p>\n        <div style='background-color: #f9f9f9; padding: 20px; border-radius: 8px; border-left: 4px solid #3498db; margin: 20px 0;'>\n            <h2 style='color: #1a1a2e; margin: 0 0 10px 0;'>{{AssignmentTitle}}</h2>\n            <p style='color: #666; margin: 0;'><strong>Due Date:</strong> {{DueDate}}</p>\n        </div>\n        <p style='color: #333; font-size: 16px; line-height: 1.6;'>Log in to your Greyboard account to view the full details.</p>\n    </div>\n    <div style='text-align: center; padding: 20px; background-color: #f5f5f5; color: #888; font-size: 12px;'>\n        <p>&copy; 2026 Greyboard LMS. All rights reserved.</p>\n    </div>\n</div>", false, null, null, "New Assignment: {{AssignmentTitle}}", 4 }
                });

            migrationBuilder.CreateIndex(
                name: "IX_EmailTemplates_CreatedOn",
                table: "EmailTemplates",
                column: "CreatedOn");

            migrationBuilder.CreateIndex(
                name: "IX_EmailTemplates_IsDeleted",
                table: "EmailTemplates",
                column: "IsDeleted");

            migrationBuilder.CreateIndex(
                name: "IX_EmailTemplates_Type",
                table: "EmailTemplates",
                column: "Type",
                unique: true);
        }

        /// <inheritdoc />
        protected override void Down(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.DropTable(
                name: "EmailTemplates");
        }
    }
}
