using Microsoft.EntityFrameworkCore.Migrations;

#nullable disable

namespace LeanAssistant.Infrastructure.Persistence.Migrations
{
    /// <inheritdoc />
    public partial class AddFactoryEscalationMinutes : Migration
    {
        /// <inheritdoc />
        protected override void Up(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.AddColumn<int>(
                name: "EscalationMinutes",
                table: "Factories",
                type: "integer",
                nullable: false,
                defaultValue: 10);
        }

        /// <inheritdoc />
        protected override void Down(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.DropColumn(
                name: "EscalationMinutes",
                table: "Factories");
        }
    }
}
