using AsiBackbone.AspNetCore.DependencyInjection;
using AsiBackbone.Core.Audit;
using AsiBackbone.Core.Emissions;
using AsiBackbone.DependencyInjection;
using AsiBackbone.EntityFrameworkCore;
using AsiBackbone.EntityFrameworkCore.Audit;
using AsiBackbone.OpenTelemetry;
using AsiBackbone.Signing.LocalDevelopment;
using AsiBackbone.Signing.ManagedKey;
using AsiBackbone.Storage.InMemory;

namespace AsiBackbone.Samples.DocumentationExamples;

// Code from docs/articles/add-asibackbone-builder-facade.md.
internal static class BuilderFacadeExamples
{
    internal static void CoordinateProviders(WebApplicationBuilder builder)
    {
        // Begin example docs/articles/add-asibackbone-builder-facade.md:1
        builder.Services.AddAsiBackbone(backbone =>
        {
            backbone.UseAspNetCoreEndpointGovernance();
            backbone.UseEfCoreAuditLedger<ApplicationDbContext>();
            backbone.UseEfCoreAuditLifecycle<ApplicationDbContext>();
            backbone.UseEfCoreGovernanceOutbox<ApplicationDbContext>();
            backbone.UseGovernanceOutboxDrain();
            backbone.UseManagedKeySigning(options =>
            {
                options.KeyId = "host-owned-key";
                options.KeyVersion = "v1";
                options.ProviderName = "host-managed-key";
            });
            backbone.UseOpenTelemetryEmission();
        });
        // End example
    }

    internal static void RegisterAspNetCoreManually(WebApplicationBuilder builder)
    {
        // Begin example docs/articles/add-asibackbone-builder-facade.md:2
        builder.Services.AddAsiBackboneAspNetCore();
        // End example
    }

    internal static void UseAspNetCoreFacade(WebApplicationBuilder builder)
    {
        // Begin example docs/articles/add-asibackbone-builder-facade.md:3
        builder.Services.AddAsiBackbone(backbone =>
        {
            backbone.UseAspNetCoreEndpointGovernance();
        });
        // End example
    }

    internal static void RegisterAuditLedgerManually(WebApplicationBuilder builder)
    {
        // Begin example docs/articles/add-asibackbone-builder-facade.md:4
        builder.Services.AddScoped<IGovernanceAuditLedgerStore>(provider =>
            ActivatorUtilities.CreateInstance<EfCoreAuditLedgerStore>(
                provider,
                provider.GetRequiredService<ApplicationDbContext>()));
        // End example
    }

    internal static void UseAuditLedgerFacade(WebApplicationBuilder builder)
    {
        // Begin example docs/articles/add-asibackbone-builder-facade.md:5
        builder.Services.AddAsiBackbone(backbone =>
        {
            backbone.UseEfCoreAuditLedger<ApplicationDbContext>();
        });
        // End example
    }

    internal static void RegisterOpenTelemetryManually(WebApplicationBuilder builder)
    {
        // Begin example docs/articles/add-asibackbone-builder-facade.md:6
        builder.Services.AddSingleton(new OpenTelemetryGovernanceEmitterOptions());
        builder.Services.AddSingleton<OpenTelemetryGovernanceEmitter>();
        builder.Services.AddSingleton<IGovernanceEmitter>(provider =>
            provider.GetRequiredService<OpenTelemetryGovernanceEmitter>());
        // End example
    }

    internal static void UseOpenTelemetryFacade(WebApplicationBuilder builder)
    {
        // Begin example docs/articles/add-asibackbone-builder-facade.md:7
        builder.Services.AddAsiBackbone(backbone =>
        {
            backbone.UseOpenTelemetryEmission();
        });
        // End example
    }

    internal static void UseLocalDevelopmentProviders(WebApplicationBuilder builder)
    {
        // Begin example docs/articles/add-asibackbone-builder-facade.md:8
        builder.Services.AddAsiBackbone(backbone =>
        {
            backbone.UseInMemoryAuditLedger();
            backbone.UseInMemoryAuditLifecycle();
            backbone.UseInMemoryGovernanceOutbox();
            backbone.UseLocalDevelopmentSigning();
        });
        // End example
    }

    internal static void RegisterNothing(WebApplicationBuilder builder)
    {
        // Begin example docs/articles/add-asibackbone-builder-facade.md:9
        builder.Services.AddAsiBackbone(_ => { });
        // End example
    }

    internal static void RegisterOneProvider(WebApplicationBuilder builder)
    {
        // Begin example docs/articles/add-asibackbone-builder-facade.md:10
        builder.Services.AddAsiBackbone(backbone =>
        {
            backbone.UseOpenTelemetryEmission();
        });
        // End example
    }
}
