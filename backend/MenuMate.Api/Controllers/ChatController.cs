using System.Security.Claims;
using System.Text.Json;
using MenuMate.Api.Models.DTOs;
using MenuMate.Api.Services;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;

namespace MenuMate.Api.Controllers;

[ApiController]
[Route("api/[controller]")]
[Authorize]
public class ChatController(IChatService chatService) : ControllerBase
{
    // ── POST /api/chat ────────────────────────────────────────────────────────
    // Streams newline-delimited JSON-encoded strings so the client can read
    // chunks as they arrive without waiting for the full response body.

    [HttpPost]
    public async Task Post([FromBody] ChatRequest request)
    {
        if (request.Messages.Count == 0)
        {
            Response.StatusCode = 400;
            return;
        }

        Response.ContentType = "text/plain; charset=utf-8";
        Response.Headers.CacheControl = "no-cache";
        Response.Headers.Connection = "keep-alive";

        await foreach (var chunk in chatService.StreamChatAsync(request)
                           .WithCancellation(HttpContext.RequestAborted))
        {
            // JSON-encode each chunk so embedded newlines / quotes are safe
            await Response.WriteAsync(JsonSerializer.Serialize(chunk) + "\n");
            await Response.Body.FlushAsync();
        }
    }

    // ── GET /api/chat/conversations ───────────────────────────────────────────

    [HttpGet("conversations")]
    public async Task<ActionResult<List<ConversationSummaryDto>>> GetConversations()
    {
        var userId = User.FindFirst(ClaimTypes.NameIdentifier)?.Value;
        if (string.IsNullOrEmpty(userId)) return Unauthorized();

        var conversations = await chatService.GetConversationsAsync(userId);
        return Ok(conversations);
    }

    // ── GET /api/chat/conversations/{id} ──────────────────────────────────────

    [HttpGet("conversations/{id:guid}")]
    public async Task<ActionResult<ConversationDetailDto>> GetConversation(Guid id)
    {
        var userId = User.FindFirst(ClaimTypes.NameIdentifier)?.Value;
        if (string.IsNullOrEmpty(userId)) return Unauthorized();

        var conversation = await chatService.GetConversationAsync(id, userId);
        if (conversation is null) return NotFound();

        return Ok(conversation);
    }
}
