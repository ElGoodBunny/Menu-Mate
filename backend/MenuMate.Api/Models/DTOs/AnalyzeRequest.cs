namespace MenuMate.Api.Models.DTOs;

public record AnalyzeRequest(string MenuText, NutzerprofilDto Profil);

public record NutzerprofilDto(
    List<string> Allergien,
    List<string> Diet,
    List<string> MedicalRules);
