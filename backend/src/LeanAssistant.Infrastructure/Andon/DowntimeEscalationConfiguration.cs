using LeanAssistant.Domain.Andon;
using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;

namespace LeanAssistant.Infrastructure.Andon;

internal sealed class DowntimeEscalationConfiguration : IEntityTypeConfiguration<DowntimeEscalation>
{
    public void Configure(EntityTypeBuilder<DowntimeEscalation> builder)
    {
        builder.ToTable("DowntimeEscalations");

        builder.Property(escalation => escalation.Level)
            .HasConversion<string>()
            .HasMaxLength(32)
            .IsRequired();

        // "Once": a second escalation of the same downtime to the same level is refused here.
        builder.HasIndex(escalation => new { escalation.DowntimeId, escalation.Level })
            .IsUnique()
            .HasDatabaseName(DowntimeRepository.OneEscalationPerLevelIndex);
    }
}