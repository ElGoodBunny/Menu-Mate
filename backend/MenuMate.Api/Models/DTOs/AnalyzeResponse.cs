using System.Text.Json.Serialization;

namespace MenuMate.Api.Models.DTOs;

public record AnalyzeResponse(
    [property: JsonPropertyName("fit")]        string Fit,
    [property: JsonPropertyName("confidence")] int Confidence,
    [property: JsonPropertyName("reasons")]    List<string> Reasons,
    [property: JsonPropertyName("warnings")]   List<string> Warnings);
