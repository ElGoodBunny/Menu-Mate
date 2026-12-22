using MenuMate.Api.Data;
using MenuMate.Api.Models.Domain;
using Microsoft.EntityFrameworkCore;

namespace MenuMate.Api.Services;

// Ensures a Firebase user exists in our DB on their first request.
public class UserService(MenuMateDbContext db)
{
    public async Task EnsureExistsAsync(string uid, string? email)
    {
        if (await db.Users.AnyAsync(u => u.Id == uid))
            return;

        try
        {
            db.Users.Add(new User { Id = uid, Email = email });
            await db.SaveChangesAsync();
        }
        catch (DbUpdateException)
        {
            // Race condition: another request already created the user. Safe to ignore.
        }
    }
}
