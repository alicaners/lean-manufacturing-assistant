using System.Net;
using LeanAssistant.Application.Andon;
using LeanAssistant.Application.Identity;
using LeanAssistant.Domain.Andon;
using LeanAssistant.Domain.Identity;
using LeanAssistant.Domain.SharedKernel;
using LeanAssistant.IntegrationTests.Identity;
using LeanAssistant.IntegrationTests.Organization;
using Microsoft.EntityFrameworkCore;

namespace LeanAssistant.IntegrationTests.Andon;

[Collection(ApiCollection.Name)]
public sealed class AndonPushTests(ApiFactory factory)
{
    private readonly IdentityTestClient _api = new(factory.CreateClient());

    [Fact]
    public async Task Reported_downtime_is_pushed_to_the_technicians_who_handle_its_reason()
    {
        var admin = await _api.LoginAsAdminAsync();
        var plant = await _api.CreatePlantAsync(admin);
        var otherPlant = await _api.CreatePlantAsync(admin);
        var machine = await _api.CreateMachineAsync(admin, plant.Id);

        var users = await Task.WhenAll(
            _api.CreateSignedInUserAsync(admin, Role.Operator, plant.Id),
            _api.CreateSignedInUserAsync(admin, Role.Technician, plant.Id),
            _api.CreateSignedInUserAsync(admin, Role.Technician, plant.Id),
            _api.CreateSignedInUserAsync(admin, Role.Technician, plant.Id),
            _api.CreateSignedInUserAsync(admin, Role.Technician, otherPlant.Id));
        var (reporter, electrician, mechanic, generalist, otherPlantTechnician) =
            (users[0], users[1], users[2], users[3], users[4]);

        await GiveSpecialtyAsync(admin, electrician, plant.Id, MaintenanceSpecialty.Electrical);
        await GiveSpecialtyAsync(admin, mechanic, plant.Id, MaintenanceSpecialty.Mechanical);

        var electricianPhone = await RegisterPhoneAsync(electrician);
        await RegisterPhoneAsync(mechanic);
        var generalistPhone = await RegisterPhoneAsync(generalist);
        await RegisterPhoneAsync(otherPlantTechnician);

        var downtime = await ReportAsync(reporter, machine.Id, DowntimeReason.Electrical);

        await WaitUntilAsync(() => factory.PushNotifications.TokensFor(downtime.Id, DowntimeStatus.Open).Length > 0);

        // The electrician and the technician without a specialty; not the mechanic, not another plant.
        Assert.Equal(
            new[] { electricianPhone, generalistPhone }.Order().ToArray(),
            factory.PushNotifications.TokensFor(downtime.Id, DowntimeStatus.Open).Order().ToArray());
    }

    [Fact]
    public async Task Resolved_downtime_is_pushed_to_its_reporter()
    {
        var admin = await _api.LoginAsAdminAsync();
        var plant = await _api.CreatePlantAsync(admin);
        var machine = await _api.CreateMachineAsync(admin, plant.Id);
        var users = await Task.WhenAll(
            _api.CreateSignedInUserAsync(admin, Role.Operator, plant.Id),
            _api.CreateSignedInUserAsync(admin, Role.Technician, plant.Id));
        var (reporter, technician) = (users[0], users[1]);
        var reporterPhone = await RegisterPhoneAsync(reporter);

        var downtime = await ReportAsync(reporter, machine.Id, DowntimeReason.Mechanical);
        await _api.SendAsync(HttpMethod.Post, $"/api/downtimes/{downtime.Id}/start", technician.Tokens);
        await _api.SendAsync(
            HttpMethod.Post, $"/api/downtimes/{downtime.Id}/resolve", technician.Tokens,
            new ResolveDowntimeRequest(null));

        await WaitUntilAsync(() => factory.PushNotifications.TokensFor(downtime.Id, DowntimeStatus.Resolved).Length > 0);

        Assert.Equal(
            reporterPhone,
            Assert.Single(factory.PushNotifications.TokensFor(downtime.Id, DowntimeStatus.Resolved)));
    }

    [Fact]
    public async Task Token_that_Firebase_no_longer_knows_is_removed()
    {
        var admin = await _api.LoginAsAdminAsync();
        var plant = await _api.CreatePlantAsync(admin);
        var machine = await _api.CreateMachineAsync(admin, plant.Id);
        var users = await Task.WhenAll(
            _api.CreateSignedInUserAsync(admin, Role.Operator, plant.Id),
            _api.CreateSignedInUserAsync(admin, Role.Technician, plant.Id));
        var phone = await RegisterPhoneAsync(users[1]);
        factory.PushNotifications.Forget(phone);

        await ReportAsync(users[0], machine.Id, DowntimeReason.Quality);

        await WaitUntilAsync(() => !IsRegistered(phone));
    }

    // ---------- Helpers ----------

    private async Task GiveSpecialtyAsync(
        AuthTokens admin, SignedInUser technician, Guid plantId, MaintenanceSpecialty specialty)
    {
        var response = await _api.SendAsync(
            HttpMethod.Put, $"/api/users/{technician.User.Id}/access", admin,
            new UpdateUserAccessRequest(Role.Technician, plantId, null, specialty));

        Assert.Equal(HttpStatusCode.OK, response.StatusCode);
    }

    private async Task<string> RegisterPhoneAsync(SignedInUser user)
    {
        var token = $"test-device:{Guid.NewGuid():N}";
        var response = await _api.SendAsync(
            HttpMethod.Post, "/api/devices", user.Tokens, new RegisterDeviceRequest(token));

        Assert.Equal(HttpStatusCode.NoContent, response.StatusCode);
        return token;
    }

    private async Task<DowntimeResponse> ReportAsync(SignedInUser reporter, Guid machineId, DowntimeReason reason)
    {
        var response = await _api.SendAsync(
            HttpMethod.Post, "/api/downtimes", reporter.Tokens,
            new ReportDowntimeRequest(machineId, reason, null));

        Assert.Equal(HttpStatusCode.Created, response.StatusCode);
        return await IdentityTestClient.ReadAsync<DowntimeResponse>(response);
    }

    private bool IsRegistered(string token)
    {
        using var dbContext = factory.CreateDbContext();
        return dbContext.Set<DeviceToken>().Any(device => device.Token == token);
    }

    /// <summary>Waits until the condition holds; fails after 15 seconds.</summary>
    private static async Task WaitUntilAsync(Func<bool> condition)
    {
        var deadline = DateTimeOffset.UtcNow.AddSeconds(15);

        while (!condition())
        {
            if (DateTimeOffset.UtcNow > deadline)
            {
                Assert.Fail("The expected push notification did not happen in time.");
            }

            await Task.Delay(100);
        }
    }
}