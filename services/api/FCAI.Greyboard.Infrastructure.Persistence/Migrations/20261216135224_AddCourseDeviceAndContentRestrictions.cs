using System;
using Microsoft.EntityFrameworkCore.Migrations;

#nullable disable

namespace FCAI.Greyboard.Infrastructure.Persistence.Migrations
{
    /// <inheritdoc />
    public partial class AddCourseDeviceAndContentRestrictions : Migration
    {
        /// <inheritdoc />
        protected override void Up(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.AddColumn<bool>(
                name: "RestrictToSingleDevice",
                table: "Courses",
                type: "bit",
                nullable: false,
                defaultValue: false);

            migrationBuilder.AddColumn<bool>(
                name: "IsDownloadable",
                table: "CourseMaterials",
                type: "bit",
                nullable: false,
                defaultValue: false);

            migrationBuilder.AddColumn<bool>(
                name: "IsScreenProtected",
                table: "CourseMaterials",
                type: "bit",
                nullable: false,
                defaultValue: false);

            migrationBuilder.AddColumn<string>(
                name: "BoundDeviceId",
                table: "CourseEnrollments",
                type: "nvarchar(256)",
                maxLength: 256,
                nullable: true);

            migrationBuilder.AddColumn<string>(
                name: "BoundDeviceName",
                table: "CourseEnrollments",
                type: "nvarchar(256)",
                maxLength: 256,
                nullable: true);

            migrationBuilder.AddColumn<string>(
                name: "BoundDevicePlatform",
                table: "CourseEnrollments",
                type: "nvarchar(64)",
                maxLength: 64,
                nullable: true);

            migrationBuilder.AddColumn<DateTime>(
                name: "DeviceBoundAt",
                table: "CourseEnrollments",
                type: "datetime2",
                nullable: true);
        }

        /// <inheritdoc />
        protected override void Down(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.DropColumn(
                name: "RestrictToSingleDevice",
                table: "Courses");

            migrationBuilder.DropColumn(
                name: "IsDownloadable",
                table: "CourseMaterials");

            migrationBuilder.DropColumn(
                name: "IsScreenProtected",
                table: "CourseMaterials");

            migrationBuilder.DropColumn(
                name: "BoundDeviceId",
                table: "CourseEnrollments");

            migrationBuilder.DropColumn(
                name: "BoundDeviceName",
                table: "CourseEnrollments");

            migrationBuilder.DropColumn(
                name: "BoundDevicePlatform",
                table: "CourseEnrollments");

            migrationBuilder.DropColumn(
                name: "DeviceBoundAt",
                table: "CourseEnrollments");
        }
    }
}
