using System;
using Microsoft.EntityFrameworkCore.Migrations;

#nullable disable

namespace LeanAssistant.Infrastructure.Persistence.Migrations
{
    /// <inheritdoc />
    public partial class AddDowntimes : Migration
    {
        /// <inheritdoc />
        protected override void Up(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.CreateTable(
                name: "Downtimes",
                columns: table => new
                {
                    Id = table.Column<Guid>(type: "uuid", nullable: false),
                    FactoryId = table.Column<Guid>(type: "uuid", nullable: false),
                    LineId = table.Column<Guid>(type: "uuid", nullable: false),
                    MachineId = table.Column<Guid>(type: "uuid", nullable: false),
                    Reason = table.Column<string>(type: "character varying(32)", maxLength: 32, nullable: false),
                    Description = table.Column<string>(type: "character varying(1000)", maxLength: 1000, nullable: true),
                    Status = table.Column<string>(type: "character varying(32)", maxLength: 32, nullable: false),
                    ReportedById = table.Column<Guid>(type: "uuid", nullable: false),
                    OpenedAt = table.Column<DateTimeOffset>(type: "timestamp with time zone", nullable: false),
                    TechnicianId = table.Column<Guid>(type: "uuid", nullable: true),
                    StartedAt = table.Column<DateTimeOffset>(type: "timestamp with time zone", nullable: true),
                    ResolvedAt = table.Column<DateTimeOffset>(type: "timestamp with time zone", nullable: true),
                    ResolutionNote = table.Column<string>(type: "character varying(1000)", maxLength: 1000, nullable: true),
                    CancelledById = table.Column<Guid>(type: "uuid", nullable: true),
                    CancelledAt = table.Column<DateTimeOffset>(type: "timestamp with time zone", nullable: true),
                    CancellationReason = table.Column<string>(type: "character varying(1000)", maxLength: 1000, nullable: true),
                    CreatedAt = table.Column<DateTimeOffset>(type: "timestamp with time zone", nullable: false),
                    UpdatedAt = table.Column<DateTimeOffset>(type: "timestamp with time zone", nullable: false),
                    IsDeleted = table.Column<bool>(type: "boolean", nullable: false),
                    DeletedAt = table.Column<DateTimeOffset>(type: "timestamp with time zone", nullable: true),
                    xmin = table.Column<uint>(type: "xid", rowVersion: true, nullable: false)
                },
                constraints: table =>
                {
                    table.PrimaryKey("PK_Downtimes", x => x.Id);
                });

            migrationBuilder.CreateIndex(
                name: "IX_Downtimes_FactoryId_OpenedAt_Id",
                table: "Downtimes",
                columns: new[] { "FactoryId", "OpenedAt", "Id" });

            migrationBuilder.CreateIndex(
                name: "IX_Downtimes_FactoryId_Status_OpenedAt",
                table: "Downtimes",
                columns: new[] { "FactoryId", "Status", "OpenedAt" });

            migrationBuilder.CreateIndex(
                name: "IX_Downtimes_MachineId_Active",
                table: "Downtimes",
                column: "MachineId",
                unique: true,
                filter: "\"Status\" IN ('Open', 'InProgress') AND \"IsDeleted\" = false");

            migrationBuilder.CreateIndex(
                name: "IX_Downtimes_MachineId_OpenedAt",
                table: "Downtimes",
                columns: new[] { "MachineId", "OpenedAt" });
        }

        /// <inheritdoc />
        protected override void Down(MigrationBuilder migrationBuilder)
        {
            migrationBuilder.DropTable(
                name: "Downtimes");
        }
    }
}
