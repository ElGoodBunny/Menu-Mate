namespace MenuMate.Api.Models.Domain;

public class User
{
    public string Id { get; set; } = null!; // Firebase UID
    public string? Email { get; set; }
    public DateTime CreatedAt { get; set; } = DateTime.UtcNow;

    public UserProfile? Profile { get; set; }
    public ICollection<AnalysisHistory> AnalysisHistory { get; set; } = [];
    public ICollection<ChatConversation> Conversations { get; set; } = [];
}
