using MenuMate.Api.Models.Domain;

namespace MenuMate.Api.Models.DTOs;

public record RestaurantInfoDto(
    string Id,
    string? OsmId,
    string Name,
    string? Address,
    double? Latitude,
    double? Longitude,
    string? Phone,
    string? Website,
    double? Rating,
    int MenuItemCount,
    DateTime? LastMenuUpdate);

public record MenuDishDto(
    Guid Id,
    string Name,
    string? Description,
    string? Category,
    decimal? Price,
    string? Currency,
    MenuSource Source,
    string? ImageUrl,
    AnalyzeResponse? Analysis);

public record RestaurantMenuAnalysisRequest(
    string RestaurantId,
    string? OsmId,
    string RestaurantName,
    string? Website,
    ProfileDto? Profile);

public record RestaurantMenuAnalysisResponse(
    string RestaurantId,
    string RestaurantName,
    List<MenuDishWithAnalysis> Dishes,
    string Summary,
    int HighFitCount,
    int MediumFitCount,
    int LowFitCount);

public record MenuDishWithAnalysis(
    Guid Id,
    string Name,
    string? Description,
    decimal? Price,
    string? Category,
    AnalyzeResponse Analysis);

public record UploadMenuImageRequest(
    string RestaurantId,
    string RestaurantName,
    string? OsmId,
    string ImageBase64,
    string MimeType);

public record MenuExtractionResult(
    List<ExtractedDish> Dishes,
    string RawText);

public record ExtractedDish(
    string Name,
    string? Description,
    decimal? Price,
    string? Category);
