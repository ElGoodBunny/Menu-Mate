using MenuMate.Api.Models.DTOs;

namespace MenuMate.Api.Services;

public interface IChatService
{
    IAsyncEnumerable<string> StreamChatAsync(ChatRequest request);
    Task<List<ConversationSummaryDto>> GetConversationsAsync(string userId);
    Task<ConversationDetailDto?> GetConversationAsync(Guid id, string userId);
}
