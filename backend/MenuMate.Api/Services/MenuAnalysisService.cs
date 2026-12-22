using MenuMate.Api.Models.DTOs;
using Microsoft.SemanticKernel;
using Microsoft.SemanticKernel.Connectors.OpenAI;
using System.Text.Json;

namespace MenuMate.Api.Services;

public class MenuAnalysisService(Kernel kernel) : IMenuAnalysisService
{
    // Same logic as the Dart LlmService, but lives on the server.
    // The OpenAI API key never leaves the backend.
    private const string PromptTemplate = """
        Du bist MenuMate. Bewerte wie gut ein Gericht zum Nutzerprofil passt.
        Antworte NUR als reines JSON ohne Markdown oder Code-Blöcke:
        {"fit":"low|medium|high","confidence":0-100,"reasons":[...],"warnings":[...]}

        Profil:
        Allergien: {{$allergien}}
        Ernährung: {{$diet}}
        Regeln:    {{$medicalRules}}

        Menütext:
        {{$menuText}}
        """;

    public async Task<AnalyzeResponse> AnalyzeAsync(AnalyzeRequest request)
    {
#pragma warning disable SKEXP0010
        var executionSettings = new OpenAIPromptExecutionSettings
        {
            Temperature = 0.2,
            MaxTokens = 500,
        };
#pragma warning restore SKEXP0010

        var function = kernel.CreateFunctionFromPrompt(PromptTemplate, executionSettings);

        var result = await kernel.InvokeAsync(function, new KernelArguments
        {
            ["allergien"]    = string.Join(", ", request.Profil.Allergien),
            ["diet"]         = string.Join(", ", request.Profil.Diet),
            ["medicalRules"] = string.Join(", ", request.Profil.MedicalRules),
            ["menuText"]     = request.MenuText,
        });

        var raw = result.GetValue<string>()!.Trim();

        // Strip markdown code fences the model might add despite instructions
        if (raw.StartsWith("```"))
        {
            raw = string.Join("\n",
                raw.Split('\n')
                   .Skip(1)
                   .TakeWhile(l => !l.StartsWith("```")));
        }

        return JsonSerializer.Deserialize<AnalyzeResponse>(raw, new JsonSerializerOptions
        {
            PropertyNameCaseInsensitive = true,
        }) ?? throw new InvalidOperationException("Could not parse LLM response into AnalyzeResponse.");
    }
}
