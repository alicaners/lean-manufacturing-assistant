using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;

namespace LeanAssistant.Infrastructure.Idempotency;

public sealed class IdempotencyRecordConfiguration : IEntityTypeConfiguration<IdempotencyRecord>
{
    public void Configure(EntityTypeBuilder<IdempotencyRecord> builder)
    {
        builder.ToTable("IdempotencyRecords");

        builder.HasKey(record => record.Id);

        builder.Property(record => record.Key)
            .HasMaxLength(IdempotencyRecord.KeyMaxLength)
            .IsRequired();

        // SHA-256 written as hex.
        builder.Property(record => record.Fingerprint)
            .HasMaxLength(64)
            .IsRequired();

        builder.Property(record => record.ContentType)
            .HasMaxLength(100);

        builder.Ignore(record => record.IsCompleted);

        // Two requests with the same key at the same moment: the database lets only one start.
        builder.HasIndex(record => new { record.UserId, record.Key })
            .IsUnique()
            .HasDatabaseName(IdempotencyStore.UniqueKeyIndex);

        // The hourly clean-up deletes by age.
        builder.HasIndex(record => record.CreatedAt);
    }
}