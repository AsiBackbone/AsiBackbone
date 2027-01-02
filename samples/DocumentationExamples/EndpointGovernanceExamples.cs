using AsiBackbone.AspNetCore.DependencyInjection;
using AsiBackbone.AspNetCore.Endpoints;
using AsiBackbone.Core.Constraints;
using AsiBackbone.Core.Decisions;
using AsiBackbone.Core.Evaluation;
using Microsoft.AspNetCore.Mvc;

namespace AsiBackbone.Samples.DocumentationExamples;

// Code from docs/articles/aspnetcore-endpoint-governance.md.
internal sealed class EndpointGovernanceExamples : ControllerBase
{
    internal static void RegisterServicesAndMiddleware(WebApplicationBuilder builder)
    {
        // Begin example docs/articles/aspnetcore-endpoint-governance.md:1
        builder.Services.AddAsiBackboneAspNetCore();

        WebApplication app = builder.Build();

        app.UseAsiBackboneEndpointGovernance();
        // End example
    }

    internal static void OrderMiddleware(WebApplication app)
    {
        // Begin example docs/articles/aspnetcore-endpoint-governance.md:2
        app.UseRouting();
        app.UseAuthentication();
        app.UseAuthorization();
        app.UseAsiBackboneEndpointGovernance();
        // End example
    }

    internal static void RequireRoutingRegistration(WebApplication app)
    {
        // Begin example docs/articles/aspnetcore-endpoint-governance.md:3
        app.UseRouting();
        app.UseAsiBackboneEndpointGovernance(requireEndpointRoutingRegistered: true);
        // End example
    }

    internal static void GovernMinimalApiEndpoint(WebApplication app, Delegate handler)
    {
        // Begin example docs/articles/aspnetcore-endpoint-governance.md:4
        app.MapPost("/high-risk-action", handler)
            .MarkGovernancePolicy<MyStrictPolicy>()
            .RequireAcknowledgment()
            .RequireCapabilityGrant("robotics.execute")
            .EmitGovernanceAudit();
        // End example
    }

    internal static void ShortCircuitEndpoint(WebApplication app, Delegate handler)
    {
        // Begin example docs/articles/aspnetcore-endpoint-governance.md:6
        app.MapPost("/high-risk-action", handler)
            .MarkGovernancePolicy<MyStrictPolicy>()
            .ShortCircuitOnFirstDenial();
        // End example
    }

    // Begin example docs/articles/aspnetcore-endpoint-governance.md:7
    [GovernancePolicy(typeof(MyStrictPolicy))]
    [RequireAcknowledgment]
    [RequireCapabilityGrant("robotics.execute")]
    [EmitGovernanceAudit]
    public IActionResult ExecuteHighRiskAction()
    {
        return Ok();
    }
    // End example

    // Begin example docs/articles/aspnetcore-endpoint-governance.md:8
    [GovernancePolicy(typeof(MyStrictPolicy))]
    [ShortCircuitOnFirstDenial]
    public IActionResult ExecuteLatencySensitiveAction()
    {
        return Ok();
    }
    // End example

    internal static void FailClosed(WebApplicationBuilder builder)
    {
        // Begin example docs/articles/aspnetcore-endpoint-governance.md:9
        builder.Services.Configure<EndpointGovernanceOptions>(options =>
        {
            options.FailClosedWhenPolicyEvaluatorMissing = true;
            options.FailClosedWhenCapabilityValidatorMissing = true;
            options.FailClosedWhenAuditSinkMissing = true;
        });
        // End example
    }

    internal static void ReturnProblemDetails(WebApplicationBuilder builder)
    {
        // Begin example docs/articles/aspnetcore-endpoint-governance.md:10
        builder.Services.Configure<EndpointGovernanceOptions>(options =>
        {
            options.DefaultForbiddenResultFactory = _ => Results.Problem(
                title: "Forbidden.",
                detail: "The request is not allowed.",
                statusCode: StatusCodes.Status403Forbidden);
        });
        // End example
    }

    internal static void ReduceMetadata(WebApplicationBuilder builder)
    {
        // Begin example docs/articles/aspnetcore-endpoint-governance.md:11
        builder.Services.Configure<EndpointGovernanceOptions>(options =>
        {
            options.MetadataMode = EndpointGovernanceMetadataMode.Reduced;
        });
        // End example
    }

    internal static void EnableDevelopmentDiagnostics(WebApplicationBuilder builder)
    {
        // Begin example docs/articles/aspnetcore-endpoint-governance.md:12
        builder.Services.Configure<EndpointGovernanceOptions>(options =>
        {
            options.EnableDevelopmentDiagnostics = builder.Environment.IsDevelopment();
            options.DevelopmentDiagnosticsDocumentationBaseUrl = "https://asibackbone.github.io/AsiBackbone/articles/";
        });
        // End example
    }

    internal static void RequireMetadata(WebApplicationBuilder builder)
    {
        // Begin example docs/articles/aspnetcore-endpoint-governance.md:13
        builder.Services.Configure<EndpointGovernanceOptions>(options =>
        {
            options.RequireGovernanceMetadata = true;
        });
        // End example
    }
}

// Begin example docs/articles/aspnetcore-endpoint-governance.md:5
public sealed class PolicyAwareDecisionPolicy : IGovernanceDecisionPolicy<GovernanceEvaluationContext>
{
    public ValueTask<GovernanceDecision> ApplyAsync(
        GovernanceEvaluationContext context,
        GovernanceDecision composedDecision,
        IReadOnlyList<ConstraintEvaluationResult> constraintResults,
        CancellationToken cancellationToken = default)
    {
        // context.Metadata["endpoint.policy_types"] carries the marked type names.
        return ValueTask.FromResult(composedDecision);
    }
}
// End example

// The page refers to this host-owned policy without showing it.
internal sealed class MyStrictPolicy : IGovernanceDecisionPolicy<GovernanceEvaluationContext>
{
    public ValueTask<GovernanceDecision> ApplyAsync(
        GovernanceEvaluationContext context,
        GovernanceDecision composedDecision,
        IReadOnlyList<ConstraintEvaluationResult> constraintResults,
        CancellationToken cancellationToken = default)
    {
        return ValueTask.FromResult(composedDecision);
    }
}
