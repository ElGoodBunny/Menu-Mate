using MenuMate.Api.Models.DTOs;
using Microsoft.SemanticKernel.ChatCompletion;

namespace MenuMate.Api.Services;

/// <summary>
/// Service for interacting with Large Language Models (LLMs) via Semantic Kernel
/// </summary>
public interface ILlmService
{
    /// <summary>
    /// Gets the chat completion service from the kernel
    /// </summary>
    IChatCompletionService GetChatCompletionService();

    /// <summary>
    /// Extracts dishes from menu text using LLM
    /// </summary>
    Task<List<ExtractedDish>> ExtractDishesFromMenuTextAsync(string menuContent);

    /// <summary>
    /// Extracts dishes from a photo of a menu using vision model
    /// </summary>
    Task<List<ExtractedDish>> ExtractDishesFromImageAsync(byte[] imageBytes, string mimeType);

    /// <summary>
    /// Analyzes a dish against a user's dietary profile
    /// </summary>
    Task<AnalyzeResponse> AnalyzeDishAsync(string dishName, string? dishDescription, ProfileDto? profile);
}
