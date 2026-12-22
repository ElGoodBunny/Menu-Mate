using System.Text.Json;
using System.Text.RegularExpressions;
using MenuMate.Api.Models.DTOs;
using Microsoft.SemanticKernel;
using Microsoft.SemanticKernel.ChatCompletion;

namespace MenuMate.Api.Services;

/// <summary>
/// Service for interacting with Large Language Models (LLMs) via Semantic Kernel
/// </summary>
public class LlmService(
    Kernel kernel,
    ILogger<LlmService> logger) : ILlmService
{
    public IChatCompletionService GetChatCompletionService()
    {
        return kernel.GetRequiredService<IChatCompletionService>();
    }

    public async Task<List<ExtractedDish>> ExtractDishesFromMenuTextAsync(string menuContent)
    {
        var chatCompletion = GetChatCompletionService();
        var chatHistory = new ChatHistory();

        chatHistory.AddSystemMessage(@"Du bist ein Menü-Parser. 
Extrahiere alle Gerichte aus dem folgenden Menütext und gib sie als JSON zurück:
{
  ""dishes"": [
    {
      ""name"": ""Gericht Name"",
      ""description"": ""Kurze Beschreibung (optional)"",
      ""price"": 12.50,
      ""category"": ""Vorspeise/Hauptgericht/Beilage/Dessert/Getränk""
    }
  ]
}
Antworte NUR mit dem JSON Array, ohne zusätzlichen Text.");

        chatHistory.AddUserMessage($"Menü:\n{menuContent}");

        var response = await chatCompletion.GetChatMessageContentAsync(chatHistory);
        var responseText = response.Content ?? "";

        return ParseDishesFromJson(responseText);
    }

    public async Task<List<ExtractedDish>> ExtractDishesFromImageAsync(byte[] imageBytes, string mimeType)
    {
        var chatCompletion = GetChatCompletionService();
        var chatHistory = new ChatHistory();

        chatHistory.AddSystemMessage(@"Du bist ein Menü-Extraktions-Assistent. 
Analysiere das Bild einer Speisekarte und extrahiere alle Gerichte im folgenden JSON-Format:
{
  ""dishes"": [
    {
      ""name"": ""Gericht Name"",
      ""description"": ""Beschreibung (optional)"",
      ""price"": 12.50,
      ""category"": ""Kategorie wie Vorspeise, Hauptgericht, Dessert""
    }
  ]
}
Antworte NUR mit dem JSON, ohne zusätzlichen Text.");

        var items = new ChatMessageContentItemCollection
        {
            new TextContent("Extrahiere alle Gerichte von dieser Speisekarte:"),
            new ImageContent(imageBytes, mimeType)
        };

        chatHistory.Add(new ChatMessageContent(AuthorRole.User, items));

        var response = await chatCompletion.GetChatMessageContentAsync(chatHistory);
        var responseText = response.Content ?? "";

        return ParseDishesFromJson(responseText);
    }

    public async Task<AnalyzeResponse> AnalyzeDishAsync(
        string dishName,
        string? dishDescription,
        ProfileDto? profile)
    {
        var chatCompletion = GetChatCompletionService();
        var chatHistory = new ChatHistory();

        chatHistory.AddSystemMessage(ProfileHelper.BuildDishAnalysisPrompt(profile));

        var dishText = dishName;
        if (!string.IsNullOrEmpty(dishDescription))
            dishText += $" - {dishDescription}";

        chatHistory.AddUserMessage($"Gericht: {dishText}");

        var response = await chatCompletion.GetChatMessageContentAsync(chatHistory);
        var responseText = response.Content ?? "";

        try
        {
            var match = Regex.Match(responseText, @"\{.*\}", RegexOptions.Singleline);
            if (match.Success)
            {
                var analysis = JsonSerializer.Deserialize<AnalyzeResponse>(match.Value);
                if (analysis != null)
                    return analysis;
            }
        }
        catch (Exception ex)
        {
            logger.LogError(ex, "Failed to parse analysis for dish {DishName}", dishName);
        }

        // Fallback
        return new AnalyzeResponse("medium", 50, new List<string> { "Analyse nicht verfügbar" }, new List<string>());
    }

    // ── Private Helper Methods ───────────────────────────────────────────────

    private List<ExtractedDish> ParseDishesFromJson(string responseText)
    {
        var dishes = new List<ExtractedDish>();

        try
        {
            var match = Regex.Match(responseText, @"\{.*\}", RegexOptions.Singleline);
            if (match.Success)
            {
                var json = JsonSerializer.Deserialize<JsonElement>(match.Value);
                if (json.TryGetProperty("dishes", out var dishesArray))
                {
                    foreach (var dishElement in dishesArray.EnumerateArray())
                    {
                        dishes.Add(new ExtractedDish(
                            dishElement.GetProperty("name").GetString() ?? "",
                            dishElement.TryGetProperty("description", out var desc) ? desc.GetString() : null,
                            dishElement.TryGetProperty("price", out var price) ? price.GetDecimal() : null,
                            dishElement.TryGetProperty("category", out var cat) ? cat.GetString() : null
                        ));
                    }
                }
            }
        }
        catch (Exception ex)
        {
            logger.LogError(ex, "Failed to parse extracted dishes from JSON");
        }

        return dishes;
    }
}
