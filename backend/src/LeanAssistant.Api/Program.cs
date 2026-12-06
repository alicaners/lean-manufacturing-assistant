using IPNetwork = System.Net.IPNetwork;
using LeanAssistant.Api.ErrorHandling;
using LeanAssistant.Api.Identity;
using LeanAssistant.Api.Middleware;
using LeanAssistant.Api.Observability;
using LeanAssistant.Api.Validation;
using LeanAssistant.Application;
using LeanAssistant.Infrastructure;
using LeanAssistant.Infrastructure.Logging;
using Microsoft.AspNetCore.Diagnostics.HealthChecks;
using Microsoft.AspNetCore.HttpOverrides;
using Serilog;
using Serilog.Events;
using System.Text.Json.Serialization;
using LeanAssistant.Api.Seeding;
using LeanAssistant.Api.Andon;
using LeanAssistant.Application.Abstractions;
using LeanAssistant.Domain.Andon;
using StackExchange.Redis;

var builder = WebApplication.CreateBuilder(args);

builder.Services.AddSerilog((services, configuration) => configuration
    .ReadFrom.Configuration(builder.Configuration)
    .ReadFrom.Services(services)
    .Enrich.FromLogContext()
    .Enrich.With<SensitiveDataEnricher>());

var databaseConnection = builder.Configuration.GetConnectionString("Database")
    ?? throw new InvalidOperationException("Connection string 'Database' is not configured.");
var redisConnection = builder.Configuration.GetConnectionString("Redis")
    ?? throw new InvalidOperationException("Connection string 'Redis' is not configured.");

builder.Services.AddInfrastructure(
    databaseConnection,
    redisConnection,
    builder.Configuration["Firebase:CredentialsFile"]);
builder.Services.AddIdentityApi(builder.Configuration);
builder.Services.AddObservability(builder.Configuration);

// NEW: In production the API sits behind Caddy. Caddy sends the client's real
// address and the original scheme (https) in X-Forwarded-* headers.
// The API port is never published, so only containers on the private Docker
// network can reach it; those are the only senders we trust.
builder.Services.Configure<ForwardedHeadersOptions>(options =>
{
    options.ForwardedHeaders = ForwardedHeaders.XForwardedFor | ForwardedHeaders.XForwardedProto;
    options.KnownIPNetworks.Add(IPNetwork.Parse("10.0.0.0/8"));
    options.KnownIPNetworks.Add(IPNetwork.Parse("172.16.0.0/12"));
    options.KnownIPNetworks.Add(IPNetwork.Parse("192.168.0.0/16"));
});

builder.Services.AddProblemDetails(options =>
    options.CustomizeProblemDetails = context =>
    {
        if (context.HttpContext.Items.TryGetValue(CorrelationIdMiddleware.ItemKey, out var correlationId))
        {
            context.ProblemDetails.Extensions["correlationId"] = correlationId;
        }
    });
builder.Services.AddExceptionHandler<GlobalExceptionHandler>();

// Real-time updates for the app. Enums travel as text, like in the REST API.
// Real-time updates for the app. Enums travel as text, like in the REST API.
// Redis backplane: with several API instances, a message sent by one also reaches
// the apps connected to the others.
builder.Services.AddSignalR()
    .AddJsonProtocol(options =>
        options.PayloadSerializerOptions.Converters.Add(new JsonStringEnumConverter()))
    .AddStackExchangeRedis(redisConnection, options =>
        options.Configuration.ChannelPrefix = RedisChannel.Literal("lean:signalr"));
        
// Outbox handler: tells the open apps about every downtime change.
builder.Services.AddScoped<IDomainEventHandler<DowntimeStatusChanged>, AndonHubNotifier>();

builder.Services.AddApplication();
builder.Services.AddControllers(options => options.Filters.Add<ValidationFilter>())
    .AddJsonOptions(options => options.JsonSerializerOptions.Converters.Add(new JsonStringEnumConverter()));

// The OpenAPI document reads these settings, so Swagger also shows enums as text.
builder.Services.ConfigureHttpJsonOptions(options =>
    options.SerializerOptions.Converters.Add(new JsonStringEnumConverter()));
builder.Services.AddOpenApi(options => options.AddDocumentTransformer<BearerSecuritySchemeTransformer>());

var app = builder.Build();

await app.EnsureBootstrapAdminAsync();
await app.SeedDemoDataAsync();
app.Services.ScheduleRecurringJobs();

// NEW: Must run first, so logging, HTTPS redirection and the rate limiter
// all see the client's real address and scheme.
app.UseForwardedHeaders();

app.UseMiddleware<CorrelationIdMiddleware>();
app.UseSerilogRequestLogging(options =>
{
    options.GetLevel = (httpContext, _, exception) =>
    {
        var path = httpContext.Request.Path;
        if (path.StartsWithSegments("/health") || path.StartsWithSegments("/ready"))
        {
            return LogEventLevel.Verbose;
        }

        return exception is not null || httpContext.Response.StatusCode >= 500
            ? LogEventLevel.Error
            : LogEventLevel.Information;
    };
});
app.UseExceptionHandler();
app.UseStatusCodePages();

if (app.Environment.IsDevelopment())
{
    app.MapOpenApi().AllowAnonymous();
    app.UseSwaggerUI(options =>
    {
        options.SwaggerEndpoint("/openapi/v1.json", "Lean Assistant API v1");
        options.EnablePersistAuthorization();
    });
}

app.UseHttpsRedirection();
app.UseAuthentication();
app.UseAuthorization();
app.UseMiddleware<PasswordChangeRequiredMiddleware>();
app.UseRateLimiter();

app.MapControllers();

// The connection closes when the access token expires; the app reconnects with a fresh one,
// so a deactivated user stops receiving updates within the token's lifetime.
app.MapHub<AndonHub>(AndonHub.Route, options => options.CloseOnAuthenticationExpiration = true);

app.MapHealthChecks("/health", new HealthCheckOptions
{
    Predicate = _ => false
}).AllowAnonymous();

app.MapHealthChecks("/ready", new HealthCheckOptions
{
    Predicate = check => check.Tags.Contains("ready")
}).AllowAnonymous();

await app.RunAsync();