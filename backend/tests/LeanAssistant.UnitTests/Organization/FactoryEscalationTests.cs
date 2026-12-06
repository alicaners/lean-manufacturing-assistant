using LeanAssistant.Domain.Organization;

namespace LeanAssistant.UnitTests.Organization;

public class FactoryEscalationTests
{
    [Fact]
    public void New_plant_escalates_after_ten_minutes()
    {
        var plant = Factory.Create("Test Plant", "TST-1");

        Assert.Equal(10, plant.EscalationMinutes);
    }

    [Fact]
    public void Escalation_time_can_be_changed()
    {
        var plant = Factory.Create("Test Plant", "TST-1");

        plant.ChangeEscalationTime(15);

        Assert.Equal(15, plant.EscalationMinutes);
    }

    [Theory]
    [InlineData(0)]
    [InlineData(-5)]
    [InlineData(121)]
    public void Escalation_time_outside_one_to_120_minutes_is_rejected(int minutes)
    {
        var plant = Factory.Create("Test Plant", "TST-1");

        Assert.Throws<ArgumentOutOfRangeException>(() => plant.ChangeEscalationTime(minutes));
    }
}