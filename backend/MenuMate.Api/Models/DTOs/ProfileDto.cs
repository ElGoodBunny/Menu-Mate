namespace MenuMate.Api.Models.DTOs;

public record ProfileDto(
    List<string> Allergien,
    List<string> Praeferenzen,
    List<string> Ziele,
    string? Religion);
