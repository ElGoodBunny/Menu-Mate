using Microsoft.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore.Design;

namespace MenuMate.Api.Data;

// Used only by EF Core CLI tools (dotnet ef migrations add / update).
// Not involved in the running application at all.
public class MenuMateDbContextFactory : IDesignTimeDbContextFactory<MenuMateDbContext>
{
    public MenuMateDbContext CreateDbContext(string[] args)
    {
        var options = new DbContextOptionsBuilder<MenuMateDbContext>()
            .UseSqlServer("Server=localhost,1433;Database=MenuMateDb;User Id=sa;Password=placeholder;TrustServerCertificate=true")
            .Options;

        return new MenuMateDbContext(options);
    }
}
