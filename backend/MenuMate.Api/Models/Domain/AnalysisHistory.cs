namespace MenuMate.Api.Models.Domain;

public class AnalysisHistory
{
    public int Id { get; set; }
    public string UserId { get; set; } = null!;
    public string MenuText { get; set; } = null!;
    public string FitLevel { get; set; } = null!;
    public int Confidence { get; set; }
    public List<string> Reasons { get; set; } = [];
    public List<string> Warnings { get; set; } = [];
    public DateTime CreatedAt { get; set; } = DateTime.UtcNow;

    public User User { get; set; } = null!;
}
