using MenuMate.Api.Services;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace MenuMate.Api.Controllers;

[ApiController]
[Route("api/[controller]")]
[Authorize]
public class RestaurantsController(OsmService osm) : ControllerBase
{
    [HttpGet("nearby")]
    public async Task<IActionResult> Nearby(
        [FromQuery] double lat,
        [FromQuery] double lng,
        [FromQuery] int radius = 1200)
    {
        var results = await osm.NearbyRestaurantsAsync(lat, lng, radius);
        return Ok(results);
    }
}
