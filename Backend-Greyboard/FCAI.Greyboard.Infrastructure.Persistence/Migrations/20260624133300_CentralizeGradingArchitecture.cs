using System;
using Microsoft.EntityFrameworkCore.Migrations;

#nullable disable

namespace FCAI.Greyboard.Infrastructure.Persistence.Migrations
{
    /// <inheritdoc />
    public partial class CentralizeGradingArchitecture : Migration
    {
        /// <inheritdoc />
        protected override void Up(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.DropForeignKey(
                name: "FK_AssignmentSubmissions_AspNetUsers_GradedByUserId",
                table: "AssignmentSubmissions");

            migrationBuilder.DropIndex(
                name: "IX_AssignmentSubmissions_GradedByUserId",
                table: "AssignmentSubmissions");

            migrationBuilder.DropColumn(
                name: "TotalPoints",
                table: "Quizzes");

            migrationBuilder.DropColumn(
                name: "GradingStatus",
                table: "QuizSubmissions");

            migrationBuilder.DropColumn(
                name: "TotalScore",
                table: "QuizSubmissions");

            migrationBuilder.DropColumn(
                name: "Points",
                table: "Attendances");

            migrationBuilder.DropColumn(
                name: "Grade",
                table: "AssignmentSubmissions");

            migrationBuilder.DropColumn(
                name: "GradedAt",
                table: "AssignmentSubmissions");

            migrationBuilder.DropColumn(
                name: "GradedByUserId",
                table: "AssignmentSubmissions");

            migrationBuilder.DropColumn(
                name: "MaxPoints",
                table: "Assignments");

            migrationBuilder.AddColumn<DateTime>(
                name: "GradedAt",
                table: "Grades",
                type: "datetime2",
                nullable: true);

            migrationBuilder.AddColumn<Guid>(
                name: "GradedByUserId",
                table: "Grades",
                type: "uniqueidentifier",
                nullable: true);

            migrationBuilder.AddColumn<string>(
                name: "GradingStatus",
                table: "Grades",
                type: "nvarchar(50)",
                maxLength: 50,
                nullable: false,
                defaultValue: "");

            migrationBuilder.AddColumn<int>(
                name: "OrderIndex",
                table: "GradeItems",
                type: "int",
                nullable: false,
                defaultValue: 0);

            migrationBuilder.CreateIndex(
                name: "IX_Grades_GradedByUserId",
                table: "Grades",
                column: "GradedByUserId");

            migrationBuilder.AddForeignKey(
                name: "FK_Grades_AspNetUsers_GradedByUserId",
                table: "Grades",
                column: "GradedByUserId",
                principalTable: "AspNetUsers",
                principalColumn: "Id");
        }

        /// <inheritdoc />
        protected override void Down(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.DropForeignKey(
                name: "FK_Grades_AspNetUsers_GradedByUserId",
                table: "Grades");

            migrationBuilder.DropIndex(
                name: "IX_Grades_GradedByUserId",
                table: "Grades");

            migrationBuilder.DropColumn(
                name: "GradedAt",
                table: "Grades");

            migrationBuilder.DropColumn(
                name: "GradedByUserId",
                table: "Grades");

            migrationBuilder.DropColumn(
                name: "GradingStatus",
                table: "Grades");

            migrationBuilder.DropColumn(
                name: "OrderIndex",
                table: "GradeItems");

            migrationBuilder.AddColumn<decimal>(
                name: "TotalPoints",
                table: "Quizzes",
                type: "decimal(18,2)",
                precision: 18,
                scale: 2,
                nullable: false,
                defaultValue: 0m);

            migrationBuilder.AddColumn<string>(
                name: "GradingStatus",
                table: "QuizSubmissions",
                type: "nvarchar(50)",
                maxLength: 50,
                nullable: false,
                defaultValue: "");

            migrationBuilder.AddColumn<decimal>(
                name: "TotalScore",
                table: "QuizSubmissions",
                type: "decimal(18,2)",
                precision: 18,
                scale: 2,
                nullable: true);

            migrationBuilder.AddColumn<decimal>(
                name: "Points",
                table: "Attendances",
                type: "decimal(18,2)",
                precision: 18,
                scale: 2,
                nullable: false,
                defaultValue: 0m);

            migrationBuilder.AddColumn<decimal>(
                name: "Grade",
                table: "AssignmentSubmissions",
                type: "decimal(18,2)",
                precision: 18,
                scale: 2,
                nullable: true);

            migrationBuilder.AddColumn<DateTime>(
                name: "GradedAt",
                table: "AssignmentSubmissions",
                type: "datetime2",
                nullable: true);

            migrationBuilder.AddColumn<Guid>(
                name: "GradedByUserId",
                table: "AssignmentSubmissions",
                type: "uniqueidentifier",
                nullable: true);

            migrationBuilder.AddColumn<decimal>(
                name: "MaxPoints",
                table: "Assignments",
                type: "decimal(18,2)",
                precision: 18,
                scale: 2,
                nullable: false,
                defaultValue: 0m);

            migrationBuilder.CreateIndex(
                name: "IX_AssignmentSubmissions_GradedByUserId",
                table: "AssignmentSubmissions",
                column: "GradedByUserId");

            migrationBuilder.AddForeignKey(
                name: "FK_AssignmentSubmissions_AspNetUsers_GradedByUserId",
                table: "AssignmentSubmissions",
                column: "GradedByUserId",
                principalTable: "AspNetUsers",
                principalColumn: "Id");
        }
    }
}
