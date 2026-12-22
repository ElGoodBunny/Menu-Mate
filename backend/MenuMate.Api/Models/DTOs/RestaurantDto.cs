namespace MenuMate.Api.Models.DTOs;

public record RestaurantSearchResult(
    string PlaceId,
    string Name,
    string Address,
    double? Rating,
    string? PriceLevel);

public record RestaurantDetails(
    string PlaceId,
    string Name,
    string Address,
    string? PhoneNumber,
    string? Website,
    string? MenuUrl,
    double? Rating,
    string? PriceLevel,
    List<string> Types,
    string? OpeningHours);
