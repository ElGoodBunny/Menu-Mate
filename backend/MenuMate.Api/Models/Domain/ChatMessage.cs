namespace MenuMate.Api.Models.Domain;

public class ChatMessage
{
    public Guid Id { get; set; } = Guid.NewGuid();
    public Guid ConversationId { get; set; }
    public string Role { get; set; } = null!; // "user", "assistant", "system"
    public string Content { get; set; } = null!;
    public DateTime CreatedAt { get; set; } = DateTime.UtcNow;

    public ChatConversation Conversation { get; set; } = null!;
}
