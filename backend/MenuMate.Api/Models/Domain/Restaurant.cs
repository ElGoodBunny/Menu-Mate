namespace MenuMate.Api.Models.Domain;

public class Restaurant
{
    public string Id { get; set; } = Guid.NewGuid().ToString();

    // OSM data
    public string? OsmId { get; set; }
    public string? OsmType { get; set; }

    public string Name { get; set; } = string.Empty;
    public string? Address { get; set; }
    public double? Latitude { get; set; }
    public double? Longitude { get; set; }
    public string? Phone { get; set; }
    public string? Website { get; set; }

    // Google Places data (optional)
    public string? GooglePlaceId { get; set; }
    public double? Rating { get; set; }

    public DateTime CreatedAt { get; set; } = DateTime.UtcNow;
    public DateTime UpdatedAt { get; set; } = DateTime.UtcNow;

    // Navigation properties
    public List<RestaurantMenu> Menus { get; set; } = new();
}
