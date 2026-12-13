using System;
using Microsoft.EntityFrameworkCore.Migrations;

#nullable disable

namespace FCAI.Greyboard.Infrastructure.Persistence.Migrations
{
    /// <inheritdoc />
    public partial class AddEmailVerificationOtpAndPurpose : Migration
    {
        /// <inheritdoc />
        protected override void Up(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.AddColumn<int>(
                name: "FailedAttempts",
                table: "EmailVerificationTokens",
                type: "int",
                nullable: false,
                defaultValue: 0);

            migrationBuilder.AddColumn<DateTime>(
                name: "OtpExpiresAt",
                table: "EmailVerificationTokens",
                type: "datetime2",
                nullable: true);

            migrationBuilder.AddColumn<string>(
                name: "OtpHash",
                table: "EmailVerificationTokens",
                type: "nvarchar(128)",
                maxLength: 128,
                nullable: true);

            migrationBuilder.AddColumn<int>(
                name: "Purpose",
                table: "EmailVerificationTokens",
                type: "int",
                nullable: false,
                defaultValue: 1);

            migrationBuilder.CreateIndex(
                name: "IX_EmailVerificationTokens_UserId_Purpose_IsUsed_CreatedOn",
                table: "EmailVerificationTokens",
                columns: new[] { "UserId", "Purpose", "IsUsed", "CreatedOn" });
        }

        /// <inheritdoc />
        protected override void Down(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.DropIndex(
                name: "IX_EmailVerificationTokens_UserId_Purpose_IsUsed_CreatedOn",
                table: "EmailVerificationTokens");

            migrationBuilder.DropColumn(
                name: "FailedAttempts",
                table: "EmailVerificationTokens");

            migrationBuilder.DropColumn(
                name: "OtpExpiresAt",
                table: "EmailVerificationTokens");

            migrationBuilder.DropColumn(
                name: "OtpHash",
                table: "EmailVerificationTokens");

            migrationBuilder.DropColumn(
                name: "Purpose",
                table: "EmailVerificationTokens");
        }
    }
}
