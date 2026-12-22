namespace MenuMate.Api.Models.Domain;

/// <summary>
/// User profile with encrypted sensitive information.
/// Allergies, preferences, goals, and religion are stored encrypted in the database.
/// </summary>
public class UserProfile
{
    public string UserId { get; set; } = null!;

    // These properties store encrypted data in the database
    // They should be populated using EncryptionService before saving
    public string? AllergienEncrypted { get; set; }
    public string? PraeferenzenEncrypted { get; set; }
    public string? ZieleEncrypted { get; set; }
    public string? ReligionEncrypted { get; set; }

    public DateTime UpdatedAt { get; set; } = DateTime.UtcNow;

    public User User { get; set; } = null!;
}
