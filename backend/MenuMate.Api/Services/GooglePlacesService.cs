using System.Text.Json;
using MenuMate.Api.Models.DTOs;

namespace MenuMate.Api.Services;

public class GooglePlacesService(IHttpClientFactory httpClientFactory, IConfiguration config) : IGooglePlacesService
{
    private readonly string _apiKey = config["GooglePlaces:ApiKey"] ?? "";
    private const string BaseUrl = "https://maps.googleapis.com/maps/api/place";

    public async Task<List<RestaurantSearchResult>> SearchRestaurantsAsync(string query, string? location = null)
    {
        if (string.IsNullOrEmpty(_apiKey))
        {
            throw new InvalidOperationException("Google Places API key not configured");
        }

        var client = httpClientFactory.CreateClient();
        var url = $"{BaseUrl}/textsearch/json?query={Uri.EscapeDataString(query)}&type=restaurant&key={_apiKey}";

        if (!string.IsNullOrEmpty(location))
        {
            url += $"&location={Uri.EscapeDataString(location)}";
        }

        var response = await client.GetAsync(url);
        response.EnsureSuccessStatusCode();

        var content = await response.Content.ReadAsStringAsync();
        var result = JsonSerializer.Deserialize<GooglePlacesSearchResponse>(content, new JsonSerializerOptions
        {
            PropertyNameCaseInsensitive = true
        });

        if (result?.Results == null || result.Status != "OK")
        {
            return new List<RestaurantSearchResult>();
        }

        return result.Results.Select(r => new RestaurantSearchResult(
            r.PlaceId ?? "",
            r.Name ?? "",
            r.FormattedAddress ?? "",
            r.Rating,
            r.PriceLevel?.ToString()
        )).ToList();
    }

    public async Task<RestaurantDetails?> GetRestaurantDetailsAsync(string placeId)
    {
        if (string.IsNullOrEmpty(_apiKey))
        {
            throw new InvalidOperationException("Google Places API key not configured");
        }

        var client = httpClientFactory.CreateClient();
        var url = $"{BaseUrl}/details/json?place_id={Uri.EscapeDataString(placeId)}&fields=name,formatted_address,formatted_phone_number,website,rating,price_level,types,opening_hours,url&key={_apiKey}";

        var response = await client.GetAsync(url);
        response.EnsureSuccessStatusCode();

        var content = await response.Content.ReadAsStringAsync();
        var result = JsonSerializer.Deserialize<GooglePlaceDetailsResponse>(content, new JsonSerializerOptions
        {
            PropertyNameCaseInsensitive = true
        });

        if (result?.Result == null || result.Status != "OK")
        {
            return null;
        }

        var place = result.Result;
        return new RestaurantDetails(
            placeId,
            place.Name ?? "",
            place.FormattedAddress ?? "",
            place.FormattedPhoneNumber,
            place.Website,
            place.Website, // Menu URL often same as website - we'll scrape this next
            place.Rating,
            place.PriceLevel?.ToString(),
            place.Types ?? new List<string>(),
            place.OpeningHours?.WeekdayText != null
                ? string.Join("\n", place.OpeningHours.WeekdayText)
                : null
        );
    }

    // Internal DTOs for Google Places API response
    private class GooglePlacesSearchResponse
    {
        public string? Status { get; set; }
        public List<PlaceResult>? Results { get; set; }
    }

    private class GooglePlaceDetailsResponse
    {
        public string? Status { get; set; }
        public PlaceResult? Result { get; set; }
    }

    private class PlaceResult
    {
        public string? PlaceId { get; set; }
        public string? Name { get; set; }
        public string? FormattedAddress { get; set; }
        public string? FormattedPhoneNumber { get; set; }
        public string? Website { get; set; }
        public double? Rating { get; set; }
        public int? PriceLevel { get; set; }
        public List<string>? Types { get; set; }
        public OpeningHours? OpeningHours { get; set; }
    }

    private class OpeningHours
    {
        public List<string>? WeekdayText { get; set; }
    }
}
