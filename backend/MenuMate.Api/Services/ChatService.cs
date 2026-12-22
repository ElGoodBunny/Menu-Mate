using System.Security.Claims;
using System.Text;
using System.Text.Json;
using System.Text.RegularExpressions;
using MenuMate.Api.Data;
using MenuMate.Api.Models.Domain;
using MenuMate.Api.Models.DTOs;
using MenuMate.Api.Plugins;
using Microsoft.EntityFrameworkCore;
using Microsoft.SemanticKernel;
using Microsoft.SemanticKernel.Agents;
using Microsoft.SemanticKernel.ChatCompletion;
using Microsoft.SemanticKernel.Connectors.OpenAI;

#pragma warning disable SKEXP0110

namespace MenuMate.Api.Services;

public class ChatService(
    Kernel kernel,
    MenuMateDbContext db,
    IHttpContextAccessor httpContextAccessor,
    IGooglePlacesService placesService,
    IWebScraperService scraperService) : IChatService
{
    private static readonly Regex AssessmentRegex = new(
        @"<assessment>(.*?)</assessment>",
        RegexOptions.Singleline | RegexOptions.Compiled);

    // ── Streaming chat ────────────────────────────────────────────────────────

    public async IAsyncEnumerable<string> StreamChatAsync(ChatRequest request)
    {
        var restaurantPlugin = new RestaurantPlugin(placesService, scraperService);

#pragma warning disable SKEXP0001 // Type is for evaluation purposes only and is subject to change or removal in future updates. Suppress this diagnostic to proceed.
        var agent = new ChatCompletionAgent
        {
            Kernel = kernel,
            Name = "MenuMate",
            Instructions = BuildSystemPrompt(request.Profil),
            Arguments = new KernelArguments(
                new OpenAIPromptExecutionSettings
                {
                    FunctionChoiceBehavior = FunctionChoiceBehavior.Auto(options: new() { RetainArgumentTypes = true })
                }
            )
        };
#pragma warning restore SKEXP0001 // Type is for evaluation purposes only and is subject to change or removal in future updates. Suppress this diagnostic to proceed.

        agent.Kernel.Plugins.AddFromObject(restaurantPlugin, "RestaurantPlugin");

        var agentThread = new ChatHistoryAgentThread();

        // Rehydrate conversation history (text + optional image)
        foreach (var msg in request.Messages)
        {
            if (msg.Role == "user")
            {
                if (!string.IsNullOrEmpty(msg.ImageBase64))
                {
                    var items = new ChatMessageContentItemCollection();
                    if (!string.IsNullOrEmpty(msg.Content))
                        items.Add(new TextContent(msg.Content));
                    items.Add(new ImageContent(
                        Convert.FromBase64String(msg.ImageBase64),
                        msg.ImageMimeType ?? "image/jpeg"));
                    agentThread.ChatHistory.Add(new ChatMessageContent(AuthorRole.User, items));
                }
                else
                {
                    agentThread.ChatHistory.AddUserMessage(msg.Content);
                }
            }
            else if (msg.Role == "assistant")
            {
                agentThread.ChatHistory.AddAssistantMessage(msg.Content);
            }
        }

        // Stream response chunks back to the caller
        await foreach (var content in agent.InvokeStreamingAsync(agentThread))
        {
            yield return content.Message.Content ?? string.Empty;
        }

        // Persist full history (including the new assistant reply) after streaming
        var userId = httpContextAccessor.HttpContext?.User
            .FindFirst(ClaimTypes.NameIdentifier)?.Value;

        if (!string.IsNullOrEmpty(userId))
        {
            await PersistChatHistoryAsync(
                request.ConversationId, userId, agentThread.ChatHistory);
        }
    }

    // ── Conversation queries ──────────────────────────────────────────────────

    public async Task<List<ConversationSummaryDto>> GetConversationsAsync(string userId)
    {
        var rows = await db.Conversations
            .Where(c => c.UserId == userId)
            .OrderByDescending(c => c.UpdatedAt)
            .Select(c => new
            {
                c.Id,
                c.UpdatedAt,
                MessageCount = c.Messages.Count,
                FirstMessage = c.Messages
                    .Where(m => m.Role == "user")
                    .OrderBy(m => m.CreatedAt)
                    .Select(m => m.Content)
                    .FirstOrDefault() ?? "..."
            })
            .ToListAsync();

        return rows.Select(r => new ConversationSummaryDto(
            r.Id,
            r.FirstMessage.Length > 60 ? r.FirstMessage[..60] + "…" : r.FirstMessage,
            r.UpdatedAt,
            r.MessageCount
        )).ToList();
    }

    public async Task<ConversationDetailDto?> GetConversationAsync(Guid id, string userId)
    {
        var row = await db.Conversations
            .Where(c => c.Id == id && c.UserId == userId)
            .Select(c => new
            {
                c.Id,
                Messages = c.Messages.OrderBy(m => m.CreatedAt).ToList()
            })
            .FirstOrDefaultAsync();

        if (row is null) return null;

        var messages = row.Messages
            .Where(m => m.Role is "user" or "assistant")
            .Select(m =>
            {
                if (m.Role != "assistant")
                    return new ChatMessageDto(m.Role, m.Content);

                // Strip the stored <assessment> block from display text
                // and re-parse it into the structured DTO field.
                var match = AssessmentRegex.Match(m.Content);
                if (!match.Success)
                    return new ChatMessageDto(m.Role, m.Content);

                var cleanContent = AssessmentRegex.Replace(m.Content, "").Trim();
                AnalyzeResponse? assessment = null;
                try
                {
                    assessment = JsonSerializer.Deserialize<AnalyzeResponse>(
                        match.Groups[1].Value);
                }
                catch { /* malformed JSON — skip assessment */ }

                return new ChatMessageDto(m.Role, cleanContent,
                    Assessment: assessment);
            })
            .ToList();

        return new ConversationDetailDto(row.Id, messages);
    }

    // ── Persistence ───────────────────────────────────────────────────────────

    private async Task PersistChatHistoryAsync(
        Guid? conversationId,
        string userId,
        ChatHistory chatHistory)
    {
        ChatConversation conversation;
        int skipCount = 0;

        if (conversationId.HasValue)
        {
            var existing = await db.Conversations
                .FirstOrDefaultAsync(c => c.Id == conversationId.Value && c.UserId == userId);

            if (existing is not null)
            {
                // Count existing messages to only add new ones
                skipCount = await db.Messages
                    .Where(m => m.ConversationId == conversationId.Value)
                    .CountAsync();

                existing.UpdatedAt = DateTime.UtcNow;
                conversation = existing;
            }
            else
            {
                // Create a new conversation using the client-supplied ID
                conversation = new ChatConversation
                {
                    Id = conversationId.Value,
                    UserId = userId
                };
                db.Conversations.Add(conversation);
            }
        }
        else
        {
            conversation = new ChatConversation { UserId = userId };
            db.Conversations.Add(conversation);
        }

        // Skip existing messages and only add new ones
        var messagesToAdd = chatHistory
            .Where(m => m.Role != AuthorRole.System)
            .Skip(skipCount);

        foreach (var message in messagesToAdd)
        {
            conversation.Messages.Add(new ChatMessage
            {
                ConversationId = conversation.Id,
                Role = message.Role.ToString(),
                Content = message.Content ?? string.Empty
            });
        }

        await db.SaveChangesAsync();
    }

    // ── System prompt ─────────────────────────────────────────────────────────

    private static string BuildSystemPrompt(ProfileDto? profil)
    {
        var sb = new StringBuilder();
        sb.AppendLine("Du bist MenuMate, ein freundlicher KI-Ernährungsassistent.");
        sb.AppendLine("Du hilfst dem Nutzer herauszufinden, ob Speisen zu seinem Profil passen.");
        sb.AppendLine("Antworte immer auf Deutsch, präzise und hilfreich.");
        sb.AppendLine();
        sb.Append(ProfileHelper.BuildProfileSummary(profil));
        sb.AppendLine();
        sb.AppendLine("NEUE FÄHIGKEITEN:");
        sb.AppendLine("Du kannst jetzt Restaurants suchen und deren Menüs abrufen:");
        sb.AppendLine("1. search_restaurants: Suche nach Restaurants (z.B. 'italienisches Restaurant München')");
        sb.AppendLine("2. get_restaurant_details: Hole Details und Website eines Restaurants");
        sb.AppendLine("3. fetch_restaurant_menu: Lade das Menü von einer Restaurant-Website");
        sb.AppendLine();
        sb.AppendLine("ABLAUF für Restaurant-Menü-Anfragen:");
        sb.AppendLine("1. Frage nach dem Restaurant-Namen oder suche ihn mit search_restaurants");
        sb.AppendLine("2. Hole die Website mit get_restaurant_details");
        sb.AppendLine("3. Lade das Menü mit fetch_restaurant_menu");
        sb.AppendLine("4. Bewerte dann die Speisen für den Nutzer");
        sb.AppendLine();
        sb.AppendLine("WICHTIG: Wenn du ein konkretes Gericht, einen Menütext oder eine Speise bewertest,");
        sb.AppendLine("hänge IMMER am Ende deiner Antwort diese strukturierte Bewertung an:");
        sb.AppendLine(@"<assessment>{""fit"":""high|medium|low"",""confidence"":0-100,""reasons"":[""...""],""warnings"":[""...""]}</assessment>");
        sb.AppendLine();
        sb.AppendLine("Nutze \"high\" wenn das Gericht gut passt, \"medium\" bei kleinen Einschränkungen,");
        sb.AppendLine("\"low\" wenn es problematisch ist. Reasons und warnings sollen kurze Sätze sein.");
        sb.AppendLine("Bei allgemeinen Fragen (kein konkretes Gericht) lasse den <assessment>-Block weg.");
        sb.AppendLine("Falls du ein Bild erhältst, analysiere den sichtbaren Menütext oder Speisen darin.");
        sb.Append("Antworte freundlich und gesprächig.");
        return sb.ToString();
    }
}
