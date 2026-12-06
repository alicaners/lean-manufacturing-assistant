using LeanAssistant.Application.Abstractions;
using LeanAssistant.Domain.Andon;
using LeanAssistant.Domain.Identity;
using LeanAssistant.Infrastructure.Persistence;
using LeanAssistant.IntegrationTests.Andon;
using Microsoft.AspNetCore.Hosting;
using Microsoft.AspNetCore.Mvc.Testing;
using Microsoft.AspNetCore.TestHost;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.DependencyInjection;
using Testcontainers.PostgreSql;
using Testcontainers.Redis;

namespace LeanAssistant.IntegrationTests;

/// <summary>
/// Runs the real API in memory against throw-away PostgreSQL and Redis containers.
/// One instance is shared by every test in the <see cref="ApiCollection"/>.
/// </summary>
public sealed class ApiFactory : WebApplicationFactory<Program>, IAsyncLifetime
{
    public const string AdminUserName = "admin";
    public const string AdminPassword = "Integration-Test-Admin-Password";

    private readonly PostgreSqlContainer _database =
        new PostgreSqlBuilder("postgres:17-alpine").Build();

    private readonly RedisContainer _cache =
        new RedisBuilder("redis:7-alpine").Build();

    public async Task InitializeAsync()
    {
        // Both containers start at the same time.
        await Task.WhenAll(_database.StartAsync(), _cache.StartAsync());

        // The schema must exist before the app starts, because startup
        // already queries the Users table (bootstrap admin).
        await using (var dbContext = CreateDbContext())
        {
            await dbContext.Database.MigrateAsync();
        }

        // Program.cs reads these while it builds the app, so they are given as
        // environment variables, which override every other configuration source.
        SetSetting("ConnectionStrings__Database", _database.GetConnectionString());
        SetSetting("ConnectionStrings__Redis", _cache.GetConnectionString());
        SetSetting("Auth__SigningKey", "integration-test-signing-key-that-is-long-enough");
        SetSetting("Bootstrap__AdminUserName", AdminUserName);
        SetSetting("Bootstrap__AdminPassword", AdminPassword);
        SetSetting("RateLimiting__LoginPermitLimit", "1000");
    }

    /// <summary>
    /// Opens the test database directly, outside any request and without a user,
    /// for checks the API does not expose (e.g. audit entries).
    /// </summary>
    public AppDbContext CreateDbContext()
    {
        var options = new DbContextOptionsBuilder<AppDbContext>()
            .UseNpgsql(_database.GetConnectionString())
            .Options;

        return new AppDbContext(options, new NoCurrentUser());
    }

    /// <summary>Every downtime event the outbox worker has handed to handlers.</summary>
    public RecordingDowntimeHandler DowntimeEvents => Services.GetRequiredService<RecordingDowntimeHandler>();

    // NEW
    /// <summary>Every push notification the app would have sent.</summary>
    public RecordingPushSender PushNotifications => Services.GetRequiredService<RecordingPushSender>();

    protected override void ConfigureWebHost(IWebHostBuilder builder)
    {
        // Not "Development": User Secrets and Swagger stay off, like on a server.
        builder.UseEnvironment("Testing");

        builder.ConfigureTestServices(services =>
        {
            // One extra handler, so tests can see what the outbox worker delivers.
            services.AddSingleton<RecordingDowntimeHandler>();
            services.AddSingleton<IDomainEventHandler<DowntimeStatusChanged>>(
                provider => provider.GetRequiredService<RecordingDowntimeHandler>());

            // NEW: instead of Firebase. Registered last, so it replaces the real sender.
            services.AddSingleton<RecordingPushSender>();
            services.AddSingleton<IPushSender>(provider => provider.GetRequiredService<RecordingPushSender>());
        });
    }

    async Task IAsyncLifetime.DisposeAsync()
    {
        await base.DisposeAsync();
        await Task.WhenAll(_database.DisposeAsync().AsTask(), _cache.DisposeAsync().AsTask());
    }

    private static void SetSetting(string name, string value) =>
        Environment.SetEnvironmentVariable(name, value);

    /// <summary>No signed-in user: the plant scope filter does not apply.</summary>
    private sealed class NoCurrentUser : ICurrentUser
    {
        public bool IsAuthenticated => false;

        public Guid? UserId => null;

        public Role? Role => null;

        public Guid? FactoryId => null;

        public Guid? LineId => null;
    }
}