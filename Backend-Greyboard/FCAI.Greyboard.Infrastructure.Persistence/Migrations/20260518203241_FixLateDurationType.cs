using System;
using Microsoft.EntityFrameworkCore.Migrations;

#nullable disable

namespace FCAI.Greyboard.Infrastructure.Persistence.Migrations
{
    /// <inheritdoc />
    public partial class FixLateDurationType : Migration
    {
        /// <inheritdoc />
        protected override void Up(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.DropColumn(
                name: "LateDuration",
                table: "AssignmentSubmissions");

            migrationBuilder.DropColumn(
                name: "LatePenaltyDuration",
                table: "Assignments");

            migrationBuilder.AddColumn<int>(
                name: "LateDurationMinutes",
                table: "AssignmentSubmissions",
                type: "int",
                nullable: true);

            migrationBuilder.AddColumn<int>(
                name: "LatePenaltyDurationDays",
                table: "Assignments",
                type: "int",
                nullable: true);

            migrationBuilder.AddColumn<decimal>(
                name: "PlagiarismRiskThreshold",
                table: "Assignments",
                type: "decimal(18,2)",
                precision: 18,
                scale: 2,
                nullable: true);
        }

        /// <inheritdoc />
        protected override void Down(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.DropColumn(
                name: "LateDurationMinutes",
                table: "AssignmentSubmissions");

            migrationBuilder.DropColumn(
                name: "LatePenaltyDurationDays",
                table: "Assignments");

            migrationBuilder.DropColumn(
                name: "PlagiarismRiskThreshold",
                table: "Assignments");

            migrationBuilder.AddColumn<TimeSpan>(
                name: "LateDuration",
                table: "AssignmentSubmissions",
                type: "time",
                nullable: true);

            migrationBuilder.AddColumn<TimeSpan>(
                name: "LatePenaltyDuration",
                table: "Assignments",
                type: "time",
                nullable: true);
        }
    }
}
