using System.Text.Json;

namespace MenuMate.Api.Services;

// Mirrors the Dart OsmService — proxied through the backend so the
// Flutter app hits one base URL instead of Overpass directly.
public class OsmService(HttpClient http)
{
    private static readonly string[] Endpoints =
    [
        "https://overpass-api.de/api/interpreter",
        "https://overpass.kumi.systems/api/interpreter",
        "https://overpass.nchc.org.tw/api/interpreter",
    ];

    public async Task<List<RestaurantResult>> NearbyRestaurantsAsync(
        double lat, double lng, int radiusMeters = 1200, int maxResults = 25)
    {
        var query = $"""
            [out:json][timeout:15];
            (
              node(around:{radiusMeters},{lat},{lng})[amenity=restaurant];
              way(around:{radiusMeters},{lat},{lng})[amenity=restaurant];
              relation(around:{radiusMeters},{lat},{lng})[amenity=restaurant];
            );
            out center {maxResults};
            """;

        foreach (var endpoint in Endpoints)
        {
            for (int attempt = 0; attempt < 2; attempt++)
            {
                try
                {
                    using var cts = new CancellationTokenSource(TimeSpan.FromSeconds(20));
                    var response = await http.PostAsync(
                        endpoint,
                        new FormUrlEncodedContent([new KeyValuePair<string, string>("data", query)]),
                        cts.Token);

                    response.EnsureSuccessStatusCode();

                    var body = await response.Content.ReadAsStringAsync(cts.Token);
                    using var doc = JsonDocument.Parse(body);
                    var elements = doc.RootElement.GetProperty("elements").EnumerateArray();

                    var results = new List<RestaurantResult>();

                    foreach (var e in elements)
                    {
                        var tags = e.TryGetProperty("tags", out var t) ? t : default;

                        var name = tags.ValueKind != JsonValueKind.Undefined
                            && tags.TryGetProperty("name", out var n)
                                ? n.GetString() ?? "Unbenanntes Restaurant"
                                : "Unbenanntes Restaurant";

                        // Extract OSM ID
                        var osmType = e.GetProperty("type").GetString() ?? "node";
                        var osmId = e.GetProperty("id").GetInt64();
                        var osmIdString = $"{osmType}/{osmId}";

                        double rLat, rLng;
                        if (osmType == "node")
                        {
                            rLat = e.GetProperty("lat").GetDouble();
                            rLng = e.GetProperty("lon").GetDouble();
                        }
                        else
                        {
                            var center = e.GetProperty("center");
                            rLat = center.GetProperty("lat").GetDouble();
                            rLng = center.GetProperty("lon").GetDouble();
                        }

                        var street = GetTag(tags, "addr:street");
                        var number = GetTag(tags, "addr:housenumber");
                        var city = GetTag(tags, "addr:city");
                        var address = string.Join(" ", new[] { street, number, city }.Where(x => x is not null));
                        var website = GetTag(tags, "website");

                        results.Add(new RestaurantResult(name, osmIdString, rLat, rLng, address, website));
                    }

                    return results;
                }
                catch
                {
                    await Task.Delay(400 + Random.Shared.Next(600));
                }
            }
        }

        throw new Exception("Overpass ist aktuell überlastet. Bitte später erneut versuchen.");
    }

    private static string? GetTag(JsonElement tags, string key)
        => tags.ValueKind != JsonValueKind.Undefined && tags.TryGetProperty(key, out var v)
            ? v.GetString()
            : null;
}

public record RestaurantResult(string Name, string OsmId, double Lat, double Lng, string Address, string? Website);
