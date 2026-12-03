using Microsoft.EntityFrameworkCore.Migrations;

#nullable disable

namespace FCAI.Greyboard.Infrastructure.Persistence.Migrations
{
    /// <inheritdoc />
    public partial class RemoveSubmissionUniqueConstraint : Migration
    {
        /// <inheritdoc />
        protected override void Up(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.DropIndex(
                name: "IX_AssignmentSubmissions_AssignmentId_StudentUserId",
                table: "AssignmentSubmissions");

            migrationBuilder.CreateIndex(
                name: "IX_AssignmentSubmissions_AssignmentId_StudentUserId",
                table: "AssignmentSubmissions",
                columns: new[] { "AssignmentId", "StudentUserId" });
        }

        /// <inheritdoc />
        protected override void Down(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.DropIndex(
                name: "IX_AssignmentSubmissions_AssignmentId_StudentUserId",
                table: "AssignmentSubmissions");

            migrationBuilder.CreateIndex(
                name: "IX_AssignmentSubmissions_AssignmentId_StudentUserId",
                table: "AssignmentSubmissions",
                columns: new[] { "AssignmentId", "StudentUserId" },
                unique: true);
        }
    }
}
