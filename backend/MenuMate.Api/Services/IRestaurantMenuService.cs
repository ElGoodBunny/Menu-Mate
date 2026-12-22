using MenuMate.Api.Models.DTOs;

namespace MenuMate.Api.Services;

public interface IRestaurantMenuService
{
    Task<RestaurantMenuAnalysisResponse> AnalyzeRestaurantMenuAsync(
        RestaurantMenuAnalysisRequest request,
        string userId);

    Task<RestaurantInfoDto?> GetRestaurantInfoAsync(string restaurantId);

    Task<MenuExtractionResult> ExtractMenuFromImageAsync(
        string restaurantId,
        string base64Image,
        string mimeType,
        string userId);

    Task<List<MenuDishDto>> GetRestaurantMenuDishesAsync(string restaurantId);
}
