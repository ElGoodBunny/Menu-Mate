using Microsoft.EntityFrameworkCore.Migrations;

#nullable disable

namespace MenuMate.Api.Migrations
{
    /// <inheritdoc />
    public partial class EncryptedProfileFields : Migration
    {
        /// <inheritdoc />
        protected override void Up(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.DropColumn(
                name: "Allergien",
                table: "Profiles");

            migrationBuilder.DropColumn(
                name: "Praeferenzen",
                table: "Profiles");

            migrationBuilder.DropColumn(
                name: "Religion",
                table: "Profiles");

            migrationBuilder.DropColumn(
                name: "Ziele",
                table: "Profiles");

            migrationBuilder.AddColumn<string>(
                name: "AllergienEncrypted",
                table: "Profiles",
                type: "nvarchar(4000)",
                maxLength: 4000,
                nullable: true);

            migrationBuilder.AddColumn<string>(
                name: "PraeferenzenEncrypted",
                table: "Profiles",
                type: "nvarchar(4000)",
                maxLength: 4000,
                nullable: true);

            migrationBuilder.AddColumn<string>(
                name: "ReligionEncrypted",
                table: "Profiles",
                type: "nvarchar(1000)",
                maxLength: 1000,
                nullable: true);

            migrationBuilder.AddColumn<string>(
                name: "ZieleEncrypted",
                table: "Profiles",
                type: "nvarchar(4000)",
                maxLength: 4000,
                nullable: true);
        }

        /// <inheritdoc />
        protected override void Down(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.DropColumn(
                name: "AllergienEncrypted",
                table: "Profiles");

            migrationBuilder.DropColumn(
                name: "PraeferenzenEncrypted",
                table: "Profiles");

            migrationBuilder.DropColumn(
                name: "ReligionEncrypted",
                table: "Profiles");

            migrationBuilder.DropColumn(
                name: "ZieleEncrypted",
                table: "Profiles");

            migrationBuilder.AddColumn<string>(
                name: "Allergien",
                table: "Profiles",
                type: "nvarchar(max)",
                nullable: false,
                defaultValue: "");

            migrationBuilder.AddColumn<string>(
                name: "Praeferenzen",
                table: "Profiles",
                type: "nvarchar(max)",
                nullable: false,
                defaultValue: "");

            migrationBuilder.AddColumn<string>(
                name: "Religion",
                table: "Profiles",
                type: "nvarchar(max)",
                nullable: true);

            migrationBuilder.AddColumn<string>(
                name: "Ziele",
                table: "Profiles",
                type: "nvarchar(max)",
                nullable: false,
                defaultValue: "");
        }
    }
}
