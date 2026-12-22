using MenuMate.Api.Models.Domain;
using Microsoft.EntityFrameworkCore;
using System.Text.Json;

namespace MenuMate.Api.Data;

public class MenuMateDbContext(DbContextOptions<MenuMateDbContext> options) : DbContext(options)
{
    public DbSet<User> Users => Set<User>();
    public DbSet<UserProfile> Profiles => Set<UserProfile>();
    public DbSet<AnalysisHistory> AnalysisHistory => Set<AnalysisHistory>();
    public DbSet<ChatConversation> Conversations => Set<ChatConversation>();
    public DbSet<ChatMessage> Messages => Set<ChatMessage>();
    public DbSet<Restaurant> Restaurants => Set<Restaurant>();
    public DbSet<RestaurantMenu> RestaurantMenus => Set<RestaurantMenu>();

    protected override void OnModelCreating(ModelBuilder modelBuilder)
    {
        var jsonOptions = new JsonSerializerOptions();

        modelBuilder.Entity<User>(e =>
        {
            e.HasKey(u => u.Id);
            e.HasOne(u => u.Profile)
             .WithOne(p => p.User)
             .HasForeignKey<UserProfile>(p => p.UserId)
             .OnDelete(DeleteBehavior.Cascade);
            e.HasMany(u => u.AnalysisHistory)
             .WithOne(a => a.User)
             .HasForeignKey(a => a.UserId)
             .OnDelete(DeleteBehavior.Cascade);
        });

        modelBuilder.Entity<UserProfile>(e =>
        {
            e.HasKey(p => p.UserId);
            // Encrypted fields are stored as strings (Base64-encoded encrypted data)
            e.Property(p => p.AllergienEncrypted).HasMaxLength(4000);
            e.Property(p => p.PraeferenzenEncrypted).HasMaxLength(4000);
            e.Property(p => p.ZieleEncrypted).HasMaxLength(4000);
            e.Property(p => p.ReligionEncrypted).HasMaxLength(1000);
        });

        modelBuilder.Entity<AnalysisHistory>(e =>
        {
            e.HasKey(a => a.Id);
            e.Property(a => a.Reasons)
             .HasConversion(
                v => JsonSerializer.Serialize(v, jsonOptions),
                v => JsonSerializer.Deserialize<List<string>>(v, jsonOptions)!);
            e.Property(a => a.Warnings)
             .HasConversion(
                v => JsonSerializer.Serialize(v, jsonOptions),
                v => JsonSerializer.Deserialize<List<string>>(v, jsonOptions)!);
        });

        modelBuilder.Entity<ChatConversation>(e =>
        {
            e.HasKey(c => c.Id);
            e.HasOne(c => c.User)
             .WithMany(u => u.Conversations)
             .HasForeignKey(c => c.UserId)
             .OnDelete(DeleteBehavior.Cascade);
            e.HasMany(c => c.Messages)
             .WithOne(m => m.Conversation)
             .HasForeignKey(m => m.ConversationId)
             .OnDelete(DeleteBehavior.Cascade);
        });

        modelBuilder.Entity<ChatMessage>(e =>
        {
            e.HasKey(m => m.Id);
        });

        modelBuilder.Entity<Restaurant>(e =>
        {
            e.HasKey(r => r.Id);
            e.HasIndex(r => r.OsmId);
            e.HasIndex(r => r.GooglePlaceId);
            e.HasMany(r => r.Menus)
             .WithOne(m => m.Restaurant)
             .HasForeignKey(m => m.RestaurantId)
             .OnDelete(DeleteBehavior.Cascade);
        });

        modelBuilder.Entity<RestaurantMenu>(e =>
        {
            e.HasKey(m => m.Id);
            e.HasIndex(m => m.RestaurantId);
            e.Property(m => m.Source)
             .HasConversion<string>();
        });
    }
}
