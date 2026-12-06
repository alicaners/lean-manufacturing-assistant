using LeanAssistant.Application.Abstractions;
using LeanAssistant.Application.Identity;
using LeanAssistant.Infrastructure.Identity;
using LeanAssistant.Infrastructure.Persistence;
using Microsoft.EntityFrameworkCore;
using Microsoft.Extensions.DependencyInjection;
using LeanAssistant.Application.Organization;
using LeanAssistant.Infrastructure.Organization;
using LeanAssistant.Application.Andon;
using LeanAssistant.Infrastructure.Andon;
using LeanAssistant.Infrastructure.Outbox;

namespace LeanAssistant.Infrastructure;

public static class DependencyInjection
{
    public static IServiceCollection AddInfrastructure(
        this IServiceCollection services,
        string databaseConnectionString,
        string redisConnectionString)
    {
        services.AddSingleton(TimeProvider.System);
                // Scoped, not singleton: it needs the signed-in user of the current request.
        services.AddScoped<AuditInterceptor>();

        // Stateless, so one instance serves every DbContext.
        services.AddSingleton<OutboxInterceptor>();
        
        // Hands the outbox messages to their handlers in the background, in every API instance.
        services.AddHostedService<OutboxProcessor>();

        services.AddDbContext<AppDbContext>((serviceProvider, options) =>
            options
                .UseNpgsql(databaseConnectionString)
                .AddInterceptors(
                    serviceProvider.GetRequiredService<AuditInterceptor>(),
                    serviceProvider.GetRequiredService<OutboxInterceptor>()));

        // The same AppDbContext instance of the request saves the changes.
        services.AddScoped<IUnitOfWork>(serviceProvider =>
            serviceProvider.GetRequiredService<AppDbContext>());

        services.AddHealthChecks()
            .AddDbContextCheck<AppDbContext>(name: "database", tags: ["ready"])
            .AddRedis(redisConnectionString, name: "redis", tags: ["ready"]);

        // Identity: security services. All are stateless, so one instance is shared.
        services.AddSingleton<IPasswordHasher, IdentityPasswordHasher>();
        services.AddSingleton<IRefreshTokenGenerator, RefreshTokenGenerator>();
        services.AddSingleton<IAccessTokenIssuer, JwtAccessTokenIssuer>();

        // Identity: data access, one instance per request like the DbContext.
        services.AddScoped<IUserRepository, UserRepository>();
        services.AddScoped<IRefreshTokenRepository, RefreshTokenRepository>();
        
        // Organization: data access, one instance per request like the DbContext.
        services.AddScoped<IOrganizationRepository, OrganizationRepository>();
        services.AddScoped<IOrganizationDirectory, OrganizationDirectory>(); 
        
        // Andon: data access, one instance per request like the DbContext.
        services.AddScoped<IDowntimeRepository, DowntimeRepository>();
        
        // Organization: the tree cache lives in Redis, shared by every API instance.
        services.AddStackExchangeRedisCache(options =>
        {
            options.Configuration = redisConnectionString;
            options.InstanceName = "lean:";
        });
        services.AddSingleton<IOrganizationTreeCache, RedisOrganizationTreeCache>();

        return services;
    }
}