using LeanAssistant.Application.Andon;
using LeanAssistant.Domain.Andon;
using LeanAssistant.Domain.SharedKernel;

namespace LeanAssistant.UnitTests.Andon;

public class AndonPushNotifierTests
{
    [Theory]
    [InlineData(DowntimeReason.Mechanical, MaintenanceSpecialty.Mechanical)]
    [InlineData(DowntimeReason.Electrical, MaintenanceSpecialty.Electrical)]
    [InlineData(DowntimeReason.Material, MaintenanceSpecialty.Material)]
    [InlineData(DowntimeReason.Quality, MaintenanceSpecialty.Quality)]
    public void Every_reason_is_matched_with_a_specialty(DowntimeReason reason, MaintenanceSpecialty expected) =>
        Assert.Equal(expected, AndonPushNotifier.SpecialtyFor(reason));

    [Fact]
    public void Every_reason_is_covered() =>
        Assert.All(Enum.GetValues<DowntimeReason>(), reason => AndonPushNotifier.SpecialtyFor(reason));
}