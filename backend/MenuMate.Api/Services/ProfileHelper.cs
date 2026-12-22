using System.Text;
using MenuMate.Api.Models.DTOs;

namespace MenuMate.Api.Services;

public static class ProfileHelper
{
    public static string FormatAllergies(ProfileDto? profile)
    {
        return profile?.Allergien?.Count > 0
            ? string.Join(", ", profile.Allergien)
            : "keine";
    }

    public static string FormatPreferences(ProfileDto? profile)
    {
        return profile?.Praeferenzen?.Count > 0
            ? string.Join(", ", profile.Praeferenzen)
            : "keine";
    }

    public static string FormatGoals(ProfileDto? profile)
    {
        return profile?.Ziele?.Count > 0
            ? string.Join(", ", profile.Ziele)
            : "keine";
    }

    public static string FormatReligion(ProfileDto? profile)
    {
        return profile?.Religion ?? "keine";
    }

    public static string BuildProfileSummary(ProfileDto? profile)
    {
        var sb = new StringBuilder();
        sb.AppendLine("Nutzerprofil:");
        sb.AppendLine($"- Allergien:   {FormatAllergies(profile)}");
        sb.AppendLine($"- Präferenzen: {FormatPreferences(profile)}");
        sb.AppendLine($"- Ziele:       {FormatGoals(profile)}");
        sb.AppendLine($"- Religion:    {FormatReligion(profile)}");
        return sb.ToString();
    }

    public static string BuildDishAnalysisPrompt(ProfileDto? profile)
    {
        return $@"Du bist MenuMate, ein Ernährungsassistent.
Analysiere das folgende Gericht für diesen Nutzer:
- Allergien: {FormatAllergies(profile)}
- Präferenzen: {FormatPreferences(profile)}
- Ziele: {FormatGoals(profile)}

Antworte NUR mit diesem JSON Format:
{{""fit"":""high|medium|low"",""confidence"":0-100,""reasons"":[""...""],""warnings"":[""...""]}}";
    }
}
