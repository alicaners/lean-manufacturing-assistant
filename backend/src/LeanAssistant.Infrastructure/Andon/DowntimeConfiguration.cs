using LeanAssistant.Domain.Andon;
using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;

namespace LeanAssistant.Infrastructure.Andon;

internal sealed class DowntimeConfiguration : IEntityTypeConfiguration<Downtime>
{
    public void Configure(EntityTypeBuilder<Downtime> builder)
    {
        builder.ToTable("Downtimes");

        // Stored as text ("InProgress"), not as a number.
        builder.Property(downtime => downtime.Status)
            .HasConversion<string>()
            .HasMaxLength(32)
            .IsRequired();

        builder.Property(downtime => downtime.Reason)
            .HasConversion<string>()
            .HasMaxLength(32)
            .IsRequired();

        builder.Property(downtime => downtime.Description)
            .HasMaxLength(Downtime.DescriptionMaxLength);

        builder.Property(downtime => downtime.ResolutionNote)
            .HasMaxLength(Downtime.NoteMaxLength);

        builder.Property(downtime => downtime.CancellationReason)
            .HasMaxLength(Downtime.NoteMaxLength);

        // Worked out from the timestamps every time they are read; never stored.
        builder.Ignore(downtime => downtime.IsActive);
        builder.Ignore(downtime => downtime.ResponseTime);
        builder.Ignore(downtime => downtime.RepairTime);
        builder.Ignore(downtime => downtime.TotalDowntime);

        // No foreign keys to Machines, Lines or Users: each module owns its own tables
        // (docs/adr/0001). The application layer checks the machine before reporting,
        // and machines and users are never hard-deleted, so the ids stay valid.

        // One active downtime per machine (docs/business-rules.md, section 3.2).
        // The application checks first; this index stops two requests that race past that check.
        builder.HasIndex(downtime => downtime.MachineId)
            .IsUnique()
            .HasDatabaseName(DowntimeRepository.ActiveDowntimeIndex)
            .HasFilter("\"Status\" IN ('Open', 'InProgress') AND \"IsDeleted\" = false");

        // Downtime list of a plant, newest first, paged with a (OpenedAt, Id) cursor.
        builder.HasIndex(downtime => new { downtime.FactoryId, downtime.OpenedAt, downtime.Id });

        // "Open downtimes of my plant" and the escalation job's search.
        builder.HasIndex(downtime => new { downtime.FactoryId, downtime.Status, downtime.OpenedAt });

        // A machine's history and its MTTR.
        builder.HasIndex(downtime => new { downtime.MachineId, downtime.OpenedAt });
    }
}