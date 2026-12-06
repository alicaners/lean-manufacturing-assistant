using System.Net;
using LeanAssistant.Application.Identity;
using LeanAssistant.Domain.Identity;
using LeanAssistant.IntegrationTests.Organization;
using Microsoft.EntityFrameworkCore;

namespace LeanAssistant.IntegrationTests.Identity;

[Collection(ApiCollection.Name)]
public sealed class DeviceEndpointsTests(ApiFactory factory)
{
    private readonly IdentityTestClient _api = new(factory.CreateClient());

    [Fact]
    public async Task Registered_token_belongs_to_the_user()
    {
        var technician = await CreateUserAsync();
        var token = NewToken();

        var response = await RegisterAsync(technician, token);

        Assert.Equal(HttpStatusCode.NoContent, response.StatusCode);
        Assert.Equal(technician.User.Id, Assert.Single(await ReadAsync(token)).UserId);
    }

    [Fact]
    public async Task Registering_again_adds_nothing_and_the_last_user_on_the_phone_owns_it()
    {
        var first = await CreateUserAsync();
        var second = await CreateUserAsync();
        var token = NewToken();

        await RegisterAsync(first, token);
        await RegisterAsync(first, token);
        await RegisterAsync(second, token);

        Assert.Equal(second.User.Id, Assert.Single(await ReadAsync(token)).UserId);
    }

    [Fact]
    public async Task Owner_unregisters_and_others_cannot()
    {
        var owner = await CreateUserAsync();
        var someoneElse = await CreateUserAsync();
        var token = NewToken();
        await RegisterAsync(owner, token);

        var bySomeoneElse = await UnregisterAsync(someoneElse, token);
        Assert.Equal(HttpStatusCode.NoContent, bySomeoneElse.StatusCode);
        Assert.Single(await ReadAsync(token));

        var byOwner = await UnregisterAsync(owner, token);
        Assert.Equal(HttpStatusCode.NoContent, byOwner.StatusCode);
        Assert.Empty(await ReadAsync(token));
    }

    [Theory]
    [InlineData("")]
    [InlineData("   ")]
    public async Task Empty_token_is_rejected(string token)
    {
        var user = await CreateUserAsync();

        var response = await RegisterAsync(user, token);

        Assert.Equal(HttpStatusCode.BadRequest, response.StatusCode);
    }

    private async Task<SignedInUser> CreateUserAsync()
    {
        var admin = await _api.LoginAsAdminAsync();
        var plant = await _api.CreatePlantAsync(admin);
        return await _api.CreateSignedInUserAsync(admin, Role.Technician, plant.Id);
    }

    private Task<HttpResponseMessage> RegisterAsync(SignedInUser user, string token) =>
        _api.SendAsync(HttpMethod.Post, "/api/devices", user.Tokens, new RegisterDeviceRequest(token));

    private Task<HttpResponseMessage> UnregisterAsync(SignedInUser user, string token) =>
        _api.SendAsync(HttpMethod.Delete, $"/api/devices/{Uri.EscapeDataString(token)}", user.Tokens);

    // FCM tokens look like "abc123:APA91b..."; the ':' must survive the URL too.
    private static string NewToken() => $"test-device:{Guid.NewGuid():N}";

    /// <summary>The active registrations of a token, read straight from the database.</summary>
    private async Task<DeviceToken[]> ReadAsync(string token)
    {
        await using var dbContext = factory.CreateDbContext();
        return await dbContext.Set<DeviceToken>()
            .AsNoTracking()
            .Where(device => device.Token == token)
            .ToArrayAsync();
    }
}