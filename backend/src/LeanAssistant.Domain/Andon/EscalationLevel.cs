namespace LeanAssistant.Domain.Andon;

/// <summary>Who is notified about a downtime nobody has taken (docs/business-rules.md, 3.2).</summary>
public enum EscalationLevel
{
    /// <summary>After the plant's escalation time.</summary>
    Supervisor,

    /// <summary>After twice the plant's escalation time.</summary>
    Manager
}