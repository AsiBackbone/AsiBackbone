using AsiBackbone.EntityFrameworkCore;
using Microsoft.EntityFrameworkCore;

namespace AsiBackbone.Samples.DocumentationExamples;

// The pages refer to this host-owned context without showing it.
internal sealed class ApplicationDbContext(DbContextOptions<ApplicationDbContext> options) : DbContext(options)
{
    protected override void OnModelCreating(ModelBuilder modelBuilder)
    {
        modelBuilder.ApplyAsiBackboneConfigurations();
    }
}
