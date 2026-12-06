using System.Globalization;
using FluentValidation;
using LeanAssistant.Application.Abstractions;
using LeanAssistant.Application.Andon;
using LeanAssistant.Application.Identity;
using LeanAssistant.Application.Organization;
using LeanAssistant.Application.Seeding;
using LeanAssistant.Domain.Andon;
using Microsoft.Extensions.DependencyInjection;

namespace LeanAssistant.Application;

public static class DependencyInjection
{
    public static IServiceCollection AddApplication(this IServiceCollection services)
    {
        // API messages are always English, regardless of the server's OS language.
        // User-facing translations are the mobile app's responsibility.
        ValidatorOptions.Global.LanguageManager.Culture = new CultureInfo("en");

        services.AddValidatorsFromAssembly(typeof(DependencyInjection).Assembly);

        services.AddScoped<AuthService>();
        services.AddScoped<AdminBootstrapper>();
        services.AddScoped<UserManagementService>();
        services.AddScoped<OrganizationService>();
        services.AddScoped<DowntimeService>();
        services.AddScoped<DeviceService>();
        services.AddScoped<DemoDataSeeder>();

        // Outbox handlers for downtime changes: push notifications, and planning the escalations.
        services.AddScoped<IDomainEventHandler<DowntimeStatusChanged>, AndonPushNotifier>();
        services.AddScoped<IDomainEventHandler<DowntimeStatusChanged>, EscalationScheduler>();

        // Escalation: the job checks and records; the notifier sends the push through the outbox.
        services.AddScoped<EscalationJob>();
        services.AddScoped<IDomainEventHandler<DowntimeEscalated>, EscalationNotifier>();

        return services;
    }
}