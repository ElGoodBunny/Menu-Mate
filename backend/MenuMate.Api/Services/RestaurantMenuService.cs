using System.Text;
using System.Text.Json;
using System.Text.RegularExpressions;
using MenuMate.Api.Data;
using MenuMate.Api.Models.Domain;
using MenuMate.Api.Models.DTOs;
using Microsoft.EntityFrameworkCore;

namespace MenuMate.Api.Services;

public class RestaurantMenuService(
    MenuMateDbContext db,
    IWebScraperService scraper,
    IGooglePlacesService places,
    ILlmService llmService,
    ILogger<RestaurantMenuService> logger) : IRestaurantMenuService
{
    public async Task<RestaurantMenuAnalysisResponse> AnalyzeRestaurantMenuAsync(
        RestaurantMenuAnalysisRequest request,
        string userId)
    {
        // 1. Find or create restaurant
        var restaurant = await GetOrCreateRestaurantAsync(request);

        // 2. Check if we have cached menu dishes
        var cachedDishes = await db.RestaurantMenus
            .Where(m => m.RestaurantId == restaurant.Id && m.IsActive)
            .ToListAsync();

        List<RestaurantMenu> menuDishes;

        if (cachedDishes.Count > 0)
        {
            logger.LogInformation("Using cached menu for restaurant {RestaurantId}", restaurant.Id);
            menuDishes = cachedDishes;
        }
        else
        {
            // 3. Scrape and extract menu
            logger.LogInformation("No cached menu found. Scraping website for {RestaurantId}", restaurant.Id);

            string menuContent = string.Empty;

            // Try to get website from Google Places if we don't have it
            if (string.IsNullOrEmpty(restaurant.Website))
            {
                try
                {
                    logger.LogInformation("No website found, searching Google Places for {RestaurantName}", request.RestaurantName);
                    var searchResults = await places.SearchRestaurantsAsync(request.RestaurantName);
                    if (searchResults.Count > 0)
                    {
                        var details = await places.GetRestaurantDetailsAsync(searchResults[0].PlaceId);
                        if (details?.Website != null)
                        {
                            restaurant.Website = details.Website;
                            restaurant.GooglePlaceId = details.PlaceId;
                            await db.SaveChangesAsync();
                            logger.LogInformation("Found website from Google Places: {Website}", restaurant.Website);
                        }
                        else
                        {
                            logger.LogInformation("No website found in Google Places for {RestaurantName}", request.RestaurantName);
                        }
                    }
                    else
                    {
                        logger.LogInformation("No Google Places results for {RestaurantName}", request.RestaurantName);
                    }
                }
                catch (Exception ex)
                {
                    logger.LogWarning(ex, "Failed to get website from Google Places");
                }
            }

            // Scrape menu
            if (!string.IsNullOrEmpty(restaurant.Website))
            {
                try
                {
                    menuContent = await scraper.FetchMenuFromUrlAsync(restaurant.Website);
                }
                catch (Exception ex)
                {
                    logger.LogError(ex, "Failed to scrape menu from {Website}", restaurant.Website);
                }
            }

            if (string.IsNullOrWhiteSpace(menuContent))
            {
                return new RestaurantMenuAnalysisResponse(
                    restaurant.Id,
                    restaurant.Name,
                    new List<MenuDishWithAnalysis>(),
                    "Leider konnte kein Menü für dieses Restaurant gefunden werden. " +
                    "Bitte lade ein Foto der Speisekarte hoch, um die Analyse zu ermöglichen.",
                    0, 0, 0);
            }

            // 4. Extract dishes using AI
            var extractedDishes = await ExtractDishesFromMenuAsync(menuContent);

            // 5. Save dishes to database
            menuDishes = extractedDishes.Select(dish => new RestaurantMenu
            {
                RestaurantId = restaurant.Id,
                Name = dish.Name,
                Description = dish.Description,
                Price = dish.Price,
                Category = dish.Category,
                Source = MenuSource.WebCrawled,
                SourceUrl = restaurant.Website
            }).ToList();

            db.RestaurantMenus.AddRange(menuDishes);
            await db.SaveChangesAsync();
        }

        // 6. Analyze each dish against user profile
        var analyzedDishes = new List<MenuDishWithAnalysis>();
        var highFit = 0;
        var mediumFit = 0;
        var lowFit = 0;

        foreach (var dish in menuDishes)
        {
            var analysis = await AnalyzeDishAsync(dish, request.Profile);

            analyzedDishes.Add(new MenuDishWithAnalysis(
                dish.Id,
                dish.Name ?? "",
                dish.Description,
                dish.Price,
                dish.Category,
                analysis));

            switch (analysis.Fit.ToLower())
            {
                case "high": highFit++; break;
                case "medium": mediumFit++; break;
                case "low": lowFit++; break;
            }
        }

        // 7. Generate summary
        var summary = GenerateSummary(restaurant.Name, highFit, mediumFit, lowFit, menuDishes.Count);

        return new RestaurantMenuAnalysisResponse(
            restaurant.Id,
            restaurant.Name,
            analyzedDishes,
            summary,
            highFit,
            mediumFit,
            lowFit);
    }

    public async Task<RestaurantInfoDto?> GetRestaurantInfoAsync(string restaurantId)
    {
        var restaurant = await db.Restaurants
            .Include(r => r.Menus)
            .FirstOrDefaultAsync(r => r.Id == restaurantId);

        if (restaurant == null) return null;

        return new RestaurantInfoDto(
            restaurant.Id,
            restaurant.OsmId,
            restaurant.Name,
            restaurant.Address,
            restaurant.Latitude,
            restaurant.Longitude,
            restaurant.Phone,
            restaurant.Website,
            restaurant.Rating,
            restaurant.Menus.Count(m => m.IsActive),
            restaurant.Menus.Any() ? restaurant.Menus.Max(m => m.UpdatedAt) : null);
    }

    public async Task<MenuExtractionResult> ExtractMenuFromImageAsync(
        string restaurantId,
        string base64Image,
        string mimeType,
        string userId)
    {
        var imageBytes = Convert.FromBase64String(base64Image);
        var dishes = await llmService.ExtractDishesFromImageAsync(imageBytes, mimeType);
        var responseText = $"Extracted {dishes.Count} dishes from menu image";

        // Save extracted dishes to database
        var restaurant = await db.Restaurants.FindAsync(restaurantId);
        if (restaurant != null)
        {
            var menuItems = dishes.Select(dish => new RestaurantMenu
            {
                RestaurantId = restaurantId,
                Name = dish.Name,
                Description = dish.Description,
                Price = dish.Price,
                Category = dish.Category,
                Source = MenuSource.UserUploaded,
                UploadedByUserId = userId
            }).ToList();

            db.RestaurantMenus.AddRange(menuItems);
            await db.SaveChangesAsync();
        }

        return new MenuExtractionResult(dishes, responseText);
    }

    public async Task<List<MenuDishDto>> GetRestaurantMenuDishesAsync(string restaurantId)
    {
        var dishes = await db.RestaurantMenus
            .Where(m => m.RestaurantId == restaurantId && m.IsActive)
            .ToListAsync();

        return dishes.Select(d => new MenuDishDto(
            d.Id,
            d.Name ?? "",
            d.Description,
            d.Category,
            d.Price,
            d.Currency,
            d.Source,
            d.ImagePath,
            null // Analysis done separately
        )).ToList();
    }

    // ── Private Helper Methods ───────────────────────────────────────────────

    private async Task<Restaurant> GetOrCreateRestaurantAsync(RestaurantMenuAnalysisRequest request)
    {
        // Try to find by OSM ID first
        Restaurant? restaurant = null;

        if (!string.IsNullOrEmpty(request.OsmId))
        {
            restaurant = await db.Restaurants
                .FirstOrDefaultAsync(r => r.OsmId == request.OsmId);
        }

        if (restaurant == null && !string.IsNullOrEmpty(request.RestaurantId))
        {
            restaurant = await db.Restaurants
                .FirstOrDefaultAsync(r => r.Id == request.RestaurantId);
        }

        if (restaurant == null)
        {
            restaurant = new Restaurant
            {
                Id = request.RestaurantId ?? Guid.NewGuid().ToString(),
                OsmId = request.OsmId,
                Name = request.RestaurantName,
                Website = request.Website
            };

            db.Restaurants.Add(restaurant);
            await db.SaveChangesAsync();
        }

        return restaurant;
    }

    private async Task<List<ExtractedDish>> ExtractDishesFromMenuAsync(string menuContent)
    {
        return await llmService.ExtractDishesFromMenuTextAsync(menuContent);
    }

    private async Task<AnalyzeResponse> AnalyzeDishAsync(RestaurantMenu dish, ProfileDto? profile)
    {
        return await llmService.AnalyzeDishAsync(dish.Name ?? "", dish.Description, profile);
    }

    private string GenerateSummary(string restaurantName, int high, int medium, int low, int total)
    {
        var sb = new StringBuilder();
        sb.AppendLine($"**Menü-Analyse für {restaurantName}**\n");
        sb.AppendLine($"Von {total} Gerichten:");
        sb.AppendLine($"✅ {high} sehr gut geeignet");
        sb.AppendLine($"⚠️ {medium} bedingt geeignet");
        sb.AppendLine($"❌ {low} nicht empfohlen\n");

        if (high > total / 2)
        {
            sb.AppendLine("🎉 Dieses Restaurant bietet viele passende Optionen für dich!");
        }
        else if (high > 0)
        {
            sb.AppendLine("👍 Es gibt einige geeignete Gerichte für dich.");
        }
        else
        {
            sb.AppendLine("⚠️ Dieses Restaurant hat nur wenige passende Optionen.");
        }

        return sb.ToString();
    }
}
