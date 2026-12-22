using MenuMate.Api.Models.DTOs;

namespace MenuMate.Api.Services;

public interface IGooglePlacesService
{
    Task<List<RestaurantSearchResult>> SearchRestaurantsAsync(string query, string? location = null);
    Task<RestaurantDetails?> GetRestaurantDetailsAsync(string placeId);
}
