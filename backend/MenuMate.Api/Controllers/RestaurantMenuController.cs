using System.Security.Claims;
using MenuMate.Api.Models.DTOs;
using MenuMate.Api.Services;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace MenuMate.Api.Controllers;

[ApiController]
[Route("api/[controller]")]
[Authorize]
public class RestaurantMenuController(
    IRestaurantMenuService menuService,
    ILogger<RestaurantMenuController> logger) : ControllerBase
{
    /// <summary>
    /// Analyzes a restaurant's menu against user's dietary profile
    /// </summary>
    [HttpPost("analyze")]
    public async Task<ActionResult<RestaurantMenuAnalysisResponse>> AnalyzeMenu(
        [FromBody] RestaurantMenuAnalysisRequest request)
    {
        var userId = User.FindFirst(ClaimTypes.NameIdentifier)?.Value;
        if (string.IsNullOrEmpty(userId))
            return Unauthorized();

        try
        {
            var result = await menuService.AnalyzeRestaurantMenuAsync(request, userId);
            return Ok(result);
        }
        catch (Exception ex)
        {
            logger.LogError(ex, "Error analyzing restaurant menu");
            return StatusCode(500, new { error = "Failed to analyze menu" });
        }
    }

    /// <summary>
    /// Get restaurant information including menu statistics
    /// </summary>
    [HttpGet("{restaurantId}")]
    public async Task<ActionResult<RestaurantInfoDto>> GetRestaurantInfo(string restaurantId)
    {
        try
        {
            var info = await menuService.GetRestaurantInfoAsync(restaurantId);
            if (info == null)
                return NotFound();

            return Ok(info);
        }
        catch (Exception ex)
        {
            logger.LogError(ex, "Error getting restaurant info");
            return StatusCode(500, new { error = "Failed to get restaurant info" });
        }
    }

    /// <summary>
    /// Get all menu dishes for a restaurant
    /// </summary>
    [HttpGet("{restaurantId}/dishes")]
    public async Task<ActionResult<List<MenuDishDto>>> GetMenuDishes(string restaurantId)
    {
        try
        {
            var dishes = await menuService.GetRestaurantMenuDishesAsync(restaurantId);
            return Ok(dishes);
        }
        catch (Exception ex)
        {
            logger.LogError(ex, "Error getting menu dishes");
            return StatusCode(500, new { error = "Failed to get menu dishes" });
        }
    }

    /// <summary>
    /// Upload a menu image for a restaurant (community contribution)
    /// </summary>
    [HttpPost("upload-menu")]
    public async Task<ActionResult<MenuExtractionResult>> UploadMenuImage(
        [FromBody] UploadMenuImageRequest request)
    {
        var userId = User.FindFirst(ClaimTypes.NameIdentifier)?.Value;
        if (string.IsNullOrEmpty(userId))
            return Unauthorized();

        try
        {
            var result = await menuService.ExtractMenuFromImageAsync(
                request.RestaurantId,
                request.ImageBase64,
                request.MimeType,
                userId);

            return Ok(result);
        }
        catch (Exception ex)
        {
            logger.LogError(ex, "Error uploading menu image");
            return StatusCode(500, new { error = "Failed to upload menu image" });
        }
    }
}
