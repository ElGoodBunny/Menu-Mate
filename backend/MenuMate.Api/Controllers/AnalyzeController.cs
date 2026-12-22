using MenuMate.Api.Data;
using MenuMate.Api.Models.Domain;
using MenuMate.Api.Models.DTOs;
using MenuMate.Api.Services;
using Microsoft.AspNetCore.Authorization;
using Microsoft.AspNetCore.Mvc;
using System.Security.Claims;

namespace MenuMate.Api.Controllers;

[ApiController]
[Route("api/[controller]")]
[Authorize]
public class AnalyzeController(
    IMenuAnalysisService analysisService,
    UserService userService,
    MenuMateDbContext db) : ControllerBase
{
    [HttpPost]
    public async Task<ActionResult<AnalyzeResponse>> Post([FromBody] AnalyzeRequest request)
    {
        var uid   = User.FindFirstValue(ClaimTypes.NameIdentifier)!;
        var email = User.FindFirstValue(ClaimTypes.Email);

        await userService.EnsureExistsAsync(uid, email);

        var response = await analysisService.AnalyzeAsync(request);

        db.AnalysisHistory.Add(new AnalysisHistory
        {
            UserId    = uid,
            MenuText  = request.MenuText,
            FitLevel  = response.Fit,
            Confidence = response.Confidence,
            Reasons   = response.Reasons,
            Warnings  = response.Warnings,
        });
        await db.SaveChangesAsync();

        return Ok(response);
    }
}
