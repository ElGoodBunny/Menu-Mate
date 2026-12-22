using System.ComponentModel;
using MenuMate.Api.Services;
using Microsoft.SemanticKernel;

namespace MenuMate.Api.Plugins;

/// <summary>
/// Plugin that allows the AI to search for restaurants and get their menu information
/// </summary>
public class RestaurantPlugin
{
    private readonly IGooglePlacesService _placesService;
    private readonly IWebScraperService _scraperService;

    public RestaurantPlugin(IGooglePlacesService placesService, IWebScraperService scraperService)
    {
        _placesService = placesService;
        _scraperService = scraperService;
    }

    [KernelFunction("search_restaurants")]
    [Description("Sucht nach Restaurants basierend auf Name oder Beschreibung. Gibt eine Liste von Restaurants mit grundlegenden Informationen zurück.")]
    public async Task<string> SearchRestaurantsAsync(
        [Description("Der Suchbegriff (z.B. Restaurantname, Küche, oder 'italienisches Restaurant in München')")] string query,
        [Description("Optional: Standort zur Eingrenzung der Suche")] string? location = null)
    {
        try
        {
            var results = await _placesService.SearchRestaurantsAsync(query, location);

            if (results.Count == 0)
            {
                return "Keine Restaurants gefunden.";
            }

            var output = $"Gefundene Restaurants ({results.Count}):\n\n";
            for (int i = 0; i < Math.Min(5, results.Count); i++)
            {
                var r = results[i];
                output += $"{i + 1}. {r.Name}\n";
                output += $"   Adresse: {r.Address}\n";
                if (r.Rating.HasValue)
                    output += $"   Bewertung: {r.Rating:F1} ⭐\n";
                if (!string.IsNullOrEmpty(r.PriceLevel))
                    output += $"   Preisklasse: {r.PriceLevel}\n";
                output += $"   Place ID: {r.PlaceId}\n\n";
            }

            return output;
        }
        catch (Exception ex)
        {
            return $"Fehler bei der Restaurant-Suche: {ex.Message}";
        }
    }

    [KernelFunction("get_restaurant_details")]
    [Description("Ruft detaillierte Informationen zu einem Restaurant ab, einschließlich Website und Kontaktdaten. Verwende die Place ID aus der Suchfunktion.")]
    public async Task<string> GetRestaurantDetailsAsync(
        [Description("Die Google Places ID des Restaurants (erhältlich durch search_restaurants)")] string placeId)
    {
        try
        {
            var details = await _placesService.GetRestaurantDetailsAsync(placeId);

            if (details == null)
            {
                return "Restaurant nicht gefunden.";
            }

            var output = $"Restaurant: {details.Name}\n\n";
            output += $"Adresse: {details.Address}\n";

            if (!string.IsNullOrEmpty(details.PhoneNumber))
                output += $"Telefon: {details.PhoneNumber}\n";

            if (!string.IsNullOrEmpty(details.Website))
                output += $"Website: {details.Website}\n";

            if (details.Rating.HasValue)
                output += $"Bewertung: {details.Rating:F1} ⭐\n";

            if (!string.IsNullOrEmpty(details.OpeningHours))
                output += $"\nÖffnungszeiten:\n{details.OpeningHours}\n";

            return output;
        }
        catch (Exception ex)
        {
            return $"Fehler beim Abrufen der Restaurant-Details: {ex.Message}";
        }
    }

    [KernelFunction("fetch_restaurant_menu")]
    [Description("Lädt die Speisekarte von einer Restaurant-Website herunter. Verwende zuerst get_restaurant_details um die Website-URL zu erhalten.")]
    public async Task<string> FetchRestaurantMenuAsync(
        [Description("Die URL der Restaurant-Website oder Menü-Seite")] string url)
    {
        try
        {
            // Validate URL
            if (!Uri.TryCreate(url, UriKind.Absolute, out var uri) ||
                (uri.Scheme != "http" && uri.Scheme != "https"))
            {
                return "Ungültige URL angegeben.";
            }

            var menuContent = await _scraperService.FetchMenuFromUrlAsync(url);

            if (string.IsNullOrWhiteSpace(menuContent))
            {
                return "Keine Menü-Informationen auf dieser Website gefunden.";
            }

            return $"Menü von {url}:\n\n{menuContent}";
        }
        catch (HttpRequestException ex)
        {
            return $"Fehler beim Laden der Website: {ex.Message}";
        }
        catch (Exception ex)
        {
            return $"Fehler beim Abrufen des Menüs: {ex.Message}";
        }
    }
}
