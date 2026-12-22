using Microsoft.EntityFrameworkCore.Migrations;

#nullable disable

namespace MenuMate.Api.Migrations
{
    /// <inheritdoc />
    public partial class UpdateProfileFieldsFixed : Migration
    {
        /// <inheritdoc />
        protected override void Up(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.RenameColumn(
                name: "MedicalRules",
                table: "Profiles",
                newName: "Ziele");

            migrationBuilder.RenameColumn(
                name: "Diet",
                table: "Profiles",
                newName: "Praeferenzen");

            migrationBuilder.AddColumn<string>(
                name: "Religion",
                table: "Profiles",
                type: "nvarchar(max)",
                nullable: true);
        }

        /// <inheritdoc />
        protected override void Down(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.DropColumn(
                name: "Religion",
                table: "Profiles");

            migrationBuilder.RenameColumn(
                name: "Ziele",
                table: "Profiles",
                newName: "MedicalRules");

            migrationBuilder.RenameColumn(
                name: "Praeferenzen",
                table: "Profiles",
                newName: "Diet");
        }
    }
}
