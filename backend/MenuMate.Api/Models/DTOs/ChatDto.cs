namespace MenuMate.Api.Models.DTOs;

public record ChatMessageDto(
    string Role,
    string Content,
    string? ImageBase64 = null,
    string? ImageMimeType = null,
    AnalyzeResponse? Assessment = null);

public record ChatRequest(
    List<ChatMessageDto> Messages,
    ProfileDto? Profil,
    Guid? ConversationId);

public record ChatResponse(
    string Reply,
    AnalyzeResponse? Assessment);

public record ConversationSummaryDto(
    Guid Id,
    string Title,
    DateTime UpdatedAt,
    int MessageCount);

public record ConversationDetailDto(
    Guid Id,
    List<ChatMessageDto> Messages);
