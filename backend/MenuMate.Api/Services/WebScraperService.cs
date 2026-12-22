using System.Text.RegularExpressions;
using HtmlAgilityPack;

namespace MenuMate.Api.Services;

public interface IWebScraperService
{
    Task<string> FetchMenuFromUrlAsync(string url);
}

public class WebScraperService(IHttpClientFactory httpClientFactory) : IWebScraperService
{
    public async Task<string> FetchMenuFromUrlAsync(string url)
    {
        var client = httpClientFactory.CreateClient();
        client.DefaultRequestHeaders.Add("User-Agent", "Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36");

        var response = await client.GetAsync(url);
        response.EnsureSuccessStatusCode();

        var html = await response.Content.ReadAsStringAsync();
        var doc = new HtmlDocument();
        doc.LoadHtml(html);

        // Remove script and style elements
        var nodesToRemove = doc.DocumentNode.SelectNodes("//script|//style|//noscript");
        if (nodesToRemove != null)
        {
            foreach (var node in nodesToRemove)
            {
                node.Remove();
            }
        }

        // Try to find menu-specific sections
        var menuNodes = doc.DocumentNode.SelectNodes(
            "//*[contains(@class, 'menu') or contains(@id, 'menu') or " +
            "contains(@class, 'speisekarte') or contains(@id, 'speisekarte') or " +
            "contains(@class, 'food') or contains(translate(., 'ABCDEFGHIJKLMNOPQRSTUVWXYZ', 'abcdefghijklmnopqrstuvwxyz'), 'menu')]");

        string text;
        if (menuNodes != null && menuNodes.Count > 0)
        {
            // Extract text from menu-specific sections
            text = string.Join("\n\n", menuNodes.Select(n => n.InnerText));
        }
        else
        {
            // Fallback: get all text from body
            var bodyNode = doc.DocumentNode.SelectSingleNode("//body");
            text = bodyNode?.InnerText ?? doc.DocumentNode.InnerText;
        }

        // Clean up the text
        text = HtmlEntity.DeEntitize(text);
        text = Regex.Replace(text, @"\s+", " "); // Collapse whitespace
        text = Regex.Replace(text, @"( ){2,}", " "); // Remove multiple spaces
        text = text.Trim();

        // Limit length to avoid overload
        if (text.Length > 8000)
        {
            text = text.Substring(0, 8000) + "...\n[Inhalt gekürzt]";
        }

        return text;
    }
}
