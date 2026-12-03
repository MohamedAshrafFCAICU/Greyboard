using Microsoft.EntityFrameworkCore.Migrations;

#nullable disable

namespace FCAI.Greyboard.Infrastructure.Persistence.Migrations
{
    /// <inheritdoc />
    public partial class AddPlagiarismCheckStatusToAssignment : Migration
    {
        /// <inheritdoc />
        protected override void Up(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.AddColumn<string>(
                name: "PlagiarismCheckStatus",
                table: "Assignments",
                type: "nvarchar(50)",
                maxLength: 50,
                nullable: false,
                defaultValue: "NotSent");
        }

        /// <inheritdoc />
        protected override void Down(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.DropColumn(
                name: "PlagiarismCheckStatus",
                table: "Assignments");
        }
    }
}
