using LeanAssistant.Domain.Identity;
using LeanAssistant.Domain.SharedKernel;

namespace LeanAssistant.UnitTests.Identity;

public class UserTests
{
    [Fact]
    public void Create_normalizes_user_name_and_trims_full_name()
    {
        var user = User.Create("  Ali.Sezer ", " Ali Caner Sezer ", "hash", Role.Operator);

        Assert.Equal("ali.sezer", user.UserName);
        Assert.Equal("Ali Caner Sezer", user.FullName);
    }

    [Fact]
    public void New_user_is_active()
    {
        var user = User.Create("ali.sezer", "Ali Caner Sezer", "hash", Role.Operator);

        Assert.True(user.IsActive);
    }

    [Theory]
    [InlineData("")]
    [InlineData("   ")]
    public void Create_rejects_empty_user_name(string userName)
    {
        Assert.Throws<ArgumentException>(
            () => User.Create(userName, "Ali Caner Sezer", "hash", Role.Operator));
    }

    [Fact]
    public void Create_rejects_too_long_user_name()
    {
        var tooLong = new string('a', User.UserNameMaxLength + 1);

        Assert.Throws<ArgumentException>(
            () => User.Create(tooLong, "Ali Caner Sezer", "hash", Role.Operator));
    }

    [Fact]
    public void Create_rejects_unknown_role()
    {
        Assert.Throws<ArgumentOutOfRangeException>(
            () => User.Create("ali.sezer", "Ali Caner Sezer", "hash", (Role)99));
    }

    
    [Fact]
    public void AssignScope_sets_plant_and_line()
    {
        var user = User.Create("ali.sezer", "Ali Caner Sezer", "hash", Role.Operator);
        var factoryId = Guid.CreateVersion7();
        var lineId = Guid.CreateVersion7();

        user.AssignScope(factoryId, lineId);

        Assert.Equal(factoryId, user.FactoryId);
        Assert.Equal(lineId, user.LineId);
    }

    [Fact]
    public void Line_without_a_plant_is_rejected()
    {
        var user = User.Create("ali.sezer", "Ali Caner Sezer", "hash", Role.Operator);

        Assert.Throws<ArgumentException>(() => user.AssignScope(null, Guid.CreateVersion7()));
    }

    [Fact]
    public void New_user_has_no_scope()
    {
        var user = User.Create("ali.sezer", "Ali Caner Sezer", "hash", Role.Operator);

        Assert.Null(user.FactoryId);
        Assert.Null(user.LineId);
    }

    
    [Fact]
    public void ChangeRole_sets_the_new_role()
    {
        var user = User.Create("ali.sezer", "Ali Caner Sezer", "hash", Role.Operator);

        user.ChangeRole(Role.Supervisor);

        Assert.Equal(Role.Supervisor, user.Role);
    }

    [Fact]
    public void ChangeRole_rejects_an_unknown_role()
    {
        var user = User.Create("ali.sezer", "Ali Caner Sezer", "hash", Role.Operator);

        Assert.Throws<ArgumentOutOfRangeException>(() => user.ChangeRole((Role)99));
    }

    [Fact]
    public void Deactivated_user_can_be_activated_again()
    {
        var user = User.Create("ali.sezer", "Ali Caner Sezer", "hash", Role.Operator);

        user.Deactivate();
        Assert.False(user.IsActive);

        user.Activate();
        Assert.True(user.IsActive);
    }
    
    [Fact]
    public void New_user_does_not_have_to_change_password()
    {
        var user = User.Create("ali.sezer", "Ali Caner Sezer", "hash", Role.Operator);

        Assert.False(user.MustChangePassword);
    }

    [Fact]
    public void Changing_the_password_clears_a_required_change()
    {
        var user = User.Create("ali.sezer", "Ali Caner Sezer", "hash", Role.Operator);
        user.RequirePasswordChange();
        Assert.True(user.MustChangePassword);

        user.ChangePassword("new-hash");

        Assert.False(user.MustChangePassword);
        Assert.Equal("new-hash", user.PasswordHash);
    }
    
    [Fact]
    public void Technician_can_be_given_a_specialty_and_have_it_cleared()
    {
        var user = User.Create("tech.one", "Tech One", "hash", Role.Technician);

        user.AssignSpecialty(MaintenanceSpecialty.Electrical);
        Assert.Equal(MaintenanceSpecialty.Electrical, user.Specialty);

        user.AssignSpecialty(null);
        Assert.Null(user.Specialty);
    }

    [Fact]
    public void Only_a_technician_can_have_a_specialty()
    {
        var user = User.Create("operator.one", "Operator One", "hash", Role.Operator);

        Assert.Throws<InvalidOperationException>(() => user.AssignSpecialty(MaintenanceSpecialty.Mechanical));
    }

    [Fact]
    public void Leaving_the_technician_role_clears_the_specialty()
    {
        var user = User.Create("tech.two", "Tech Two", "hash", Role.Technician);
        user.AssignSpecialty(MaintenanceSpecialty.Quality);

        user.ChangeRole(Role.Supervisor);

        Assert.Null(user.Specialty);
    }
}