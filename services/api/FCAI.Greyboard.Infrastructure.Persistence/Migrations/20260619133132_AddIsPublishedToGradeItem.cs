using Microsoft.EntityFrameworkCore.Migrations;

#nullable disable

namespace FCAI.Greyboard.Infrastructure.Persistence.Migrations
{
    /// <inheritdoc />
    public partial class AddIsPublishedToGradeItem : Migration
    {
        /// <inheritdoc />
        protected override void Up(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.AddColumn<bool>(
                name: "IsPublished",
                table: "GradeItems",
                type: "bit",
                nullable: false,
                defaultValue: false);
        }

        /// <inheritdoc />
        protected override void Down(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.DropColumn(
                name: "IsPublished",
                table: "GradeItems");
        }
    }
}
