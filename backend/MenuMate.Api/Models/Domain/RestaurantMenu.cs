namespace MenuMate.Api.Models.Domain;

public class RestaurantMenu
{
    public Guid Id { get; set; }
    public string RestaurantId { get; set; } = string.Empty;

    public string? Name { get; set; }
    public string? Description { get; set; }
    public string? Category { get; set; }
    public decimal? Price { get; set; }
    public string? Currency { get; set; }

    // Source tracking
    public MenuSource Source { get; set; }
    public string? SourceUrl { get; set; }
    public string? UploadedByUserId { get; set; }
    public string? ImagePath { get; set; }

    // AI Analysis
    public string? AnalysisResult { get; set; }

    public bool IsActive { get; set; } = true;
    public DateTime CreatedAt { get; set; } = DateTime.UtcNow;
    public DateTime UpdatedAt { get; set; } = DateTime.UtcNow;

    // Navigation properties
    public Restaurant Restaurant { get; set; } = null!;
}

public enum MenuSource
{
    WebCrawled,
    UserUploaded,
    Manual
}
