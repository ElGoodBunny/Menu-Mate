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
public class ProfileController(
    MenuMateDbContext db,
    UserService userService,
    EncryptionService encryptionService) : ControllerBase
{
    [HttpGet]
    public async Task<ActionResult<ProfileDto>> Get()
    {
        var uid = User.FindFirstValue(ClaimTypes.NameIdentifier)!;
        var email = User.FindFirstValue(ClaimTypes.Email);

        await userService.EnsureExistsAsync(uid, email);

        var profile = await db.Profiles.FindAsync(uid);

        if (profile is null)
        {
            return Ok(new ProfileDto([], [], [], null));
        }

        // Decrypt sensitive data before returning to client
        var allergien = encryptionService.DecryptList(profile.AllergienEncrypted ?? "", uid);
        var praeferenzen = encryptionService.DecryptList(profile.PraeferenzenEncrypted ?? "", uid);
        var ziele = encryptionService.DecryptList(profile.ZieleEncrypted ?? "", uid);
        var religion = encryptionService.Decrypt(profile.ReligionEncrypted ?? "", uid);

        return Ok(new ProfileDto(allergien, praeferenzen, ziele, religion));
    }

    [HttpPut]
    public async Task<ActionResult<ProfileDto>> Put([FromBody] ProfileDto dto)
    {
        var uid = User.FindFirstValue(ClaimTypes.NameIdentifier)!;
        var email = User.FindFirstValue(ClaimTypes.Email);

        await userService.EnsureExistsAsync(uid, email);

        var profile = await db.Profiles.FindAsync(uid);

        if (profile is null)
        {
            profile = new UserProfile { UserId = uid };
            db.Profiles.Add(profile);
        }

        // Encrypt sensitive data before storing in database
        profile.AllergienEncrypted = encryptionService.EncryptList(dto.Allergien, uid);
        profile.PraeferenzenEncrypted = encryptionService.EncryptList(dto.Praeferenzen, uid);
        profile.ZieleEncrypted = encryptionService.EncryptList(dto.Ziele, uid);
        profile.ReligionEncrypted = encryptionService.Encrypt(dto.Religion ?? "", uid);
        profile.UpdatedAt = DateTime.UtcNow;

        await db.SaveChangesAsync();
        return Ok(dto);
    }
}
