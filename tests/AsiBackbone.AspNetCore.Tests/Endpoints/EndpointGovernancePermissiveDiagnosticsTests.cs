using AsiBackbone.AspNetCore.Correlation;
using AsiBackbone.AspNetCore.DependencyInjection;
using AsiBackbone.AspNetCore.Endpoints;
using Microsoft.AspNetCore.Http;
using Microsoft.Extensions.DependencyInjection;
using Microsoft.Extensions.Logging;
using Microsoft.Extensions.Options;
using Xunit;

namespace AsiBackbone.AspNetCore.Tests.Endpoints;

/// <summary>
/// Verifies structured warnings for intentionally permissive ASP.NET Core integration settings.
/// </summary>
public sealed class EndpointGovernancePermissiveDiagnosticsTests
{
    /// <summary>
    /// Verifies that the global missing-metadata compatibility opt-out is observable when exercised.
    /// </summary>
    [Fact]
    public async Task MissingMetadataCompatibilityOptOutLogsWarning()
    {
        var loggerProvider = new CapturingLoggerProvider();
        using ServiceProvider services = CreateServices(loggerProvider);
        var context = new DefaultHttpContext { RequestServices = services };
        context.SetEndpoint(new Endpoint(static _ => Task.CompletedTask, new EndpointMetadataCollection(), "public"));
        var middleware = new EndpointGovernanceMiddleware(
            static _ => Task.CompletedTask,
            Options.Create(new EndpointGovernanceOptions { RequireGovernanceMetadata = false }));

        await middleware.InvokeAsync(context, new ThrowingGovernanceService());

        Assert.Contains(loggerProvider.Entries, entry => entry.EventId.Id == 4200);
    }

    /// <summary>
    /// Verifies that all three missing-provider compatibility overrides produce structured warnings while preserving
    /// the remaining stages.
    /// </summary>
    [Fact]
    public async Task MissingProviderCompatibilityOptOutsLogWarnings()
    {
        var loggerProvider = new CapturingLoggerProvider();
        using ServiceProvider services = CreateServices(loggerProvider, configureEndpointOptions: options =>
        {
            options.FailClosedWhenPolicyEvaluatorMissing = false;
            options.FailClosedWhenCapabilityValidatorMissing = false;
            options.FailClosedWhenAuditSinkMissing = false;
        });
        using IServiceScope scope = services.CreateScope();
        var context = new DefaultHttpContext
        {
            RequestServices = scope.ServiceProvider,
            TraceIdentifier = "permissive-diagnostics"
        };
        scope.ServiceProvider.GetRequiredService<IHttpContextAccessor>().HttpContext = context;
        var endpoint = new Endpoint(
            static _ => Task.CompletedTask,
            new EndpointMetadataCollection(
                new GovernancePolicyAttribute(typeof(SamplePolicy)),
                new RequireCapabilityGrantAttribute("robotics.execute"),
                new EmitGovernanceAuditAttribute()),
            "permissive.providers");
        var descriptor = EndpointGovernanceDescriptor.FromEndpoint(endpoint);

        EndpointGovernanceResult result = await scope.ServiceProvider
            .GetRequiredService<IEndpointGovernanceService>()
            .EvaluateAsync(context, descriptor, TestContext.Current.CancellationToken);

        Assert.True(result.CanExecute);
        Assert.Contains(loggerProvider.Entries, entry => entry.EventId.Id == 4201);
        Assert.Contains(loggerProvider.Entries, entry => entry.EventId.Id == 4202);
        Assert.Contains(loggerProvider.Entries, entry => entry.EventId.Id == 4203);
    }

    /// <summary>
    /// Verifies that accepting a trusted inbound correlation header is observable without logging its value.
    /// </summary>
    [Fact]
    public void TrustedInboundCorrelationHeaderLogsWarningWithoutValue()
    {
        var loggerProvider = new CapturingLoggerProvider();
        using ServiceProvider services = CreateServices(loggerProvider, configureAspNetCoreOptions: options =>
            options.TrustInboundCorrelationIdHeaders = true);
        using IServiceScope scope = services.CreateScope();
        var context = new DefaultHttpContext { RequestServices = scope.ServiceProvider };
        context.Request.Headers["X-Correlation-ID"] = "caller-chosen-value";
        scope.ServiceProvider.GetRequiredService<IHttpContextAccessor>().HttpContext = context;

        GovernanceHttpRequestCorrelation correlation = scope.ServiceProvider
            .GetRequiredService<IHttpGovernanceRequestCorrelationResolver>()
            .ResolveRequestCorrelation();

        CapturedLogEntry entry = Assert.Single(loggerProvider.Entries, entry => entry.EventId.Id == 4204);
        Assert.Equal("caller-chosen-value", correlation.CorrelationId);
        Assert.DoesNotContain("caller-chosen-value", entry.Message, StringComparison.Ordinal);
    }

    private static ServiceProvider CreateServices(
        CapturingLoggerProvider loggerProvider,
        Action<EndpointGovernanceOptions>? configureEndpointOptions = null,
        Action<AspNetCoreGovernanceOptions>? configureAspNetCoreOptions = null)
    {
        ServiceCollection services = new();
        _ = services.AddLogging(builder => builder.AddProvider(loggerProvider));
        _ = services.AddAsiBackboneAspNetCore(configureAspNetCoreOptions ?? (_ => { }));
        if (configureEndpointOptions is not null)
        {
            _ = services.Configure(configureEndpointOptions);
        }

        return services.BuildServiceProvider(validateScopes: true);
    }

    private sealed class ThrowingGovernanceService : IEndpointGovernanceService
    {
        public ValueTask<EndpointGovernanceResult> EvaluateAsync(
            HttpContext httpContext,
            EndpointGovernanceDescriptor descriptor,
            CancellationToken cancellationToken = default)
        {
            throw new InvalidOperationException("An endpoint without governance metadata must not be evaluated.");
        }
    }

    private sealed class SamplePolicy;

    private sealed class CapturingLoggerProvider : ILoggerProvider
    {
        public List<CapturedLogEntry> Entries { get; } = [];

        public ILogger CreateLogger(string categoryName)
        {
            return new CapturingLogger(Entries);
        }

        public void Dispose()
        {
        }
    }

    private sealed class CapturingLogger(List<CapturedLogEntry> entries) : ILogger
    {
        public IDisposable? BeginScope<TState>(TState state) where TState : notnull
        {
            return null;
        }

        public bool IsEnabled(LogLevel logLevel)
        {
            return true;
        }

        public void Log<TState>(
            LogLevel logLevel,
            EventId eventId,
            TState state,
            Exception? exception,
            Func<TState, Exception?, string> formatter)
        {
            entries.Add(new CapturedLogEntry(logLevel, eventId, formatter(state, exception)));
        }
    }

    private sealed record CapturedLogEntry(LogLevel LogLevel, EventId EventId, string Message);
}
