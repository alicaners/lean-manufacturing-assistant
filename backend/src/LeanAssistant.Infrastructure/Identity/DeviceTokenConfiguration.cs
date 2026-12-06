using LeanAssistant.Domain.Identity;
using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Metadata.Builders;

namespace LeanAssistant.Infrastructure.Identity;

internal sealed class DeviceTokenConfiguration : IEntityTypeConfiguration<DeviceToken>
{
    public void Configure(EntityTypeBuilder<DeviceToken> builder)
    {
        builder.ToTable("DeviceTokens");

        builder.Property(device => device.Token)
            .HasMaxLength(DeviceToken.TokenMaxLength)
            .IsRequired();

        // A phone is registered once; a removed token can be registered again later.
        builder.HasIndex(device => device.Token)
            .IsUnique()
            .HasFilter("\"IsDeleted\" = false");

        // Sending a push looks up the tokens of a set of users.
        builder.HasIndex(device => device.UserId);
    }
}