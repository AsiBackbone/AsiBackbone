// Code from docs/articles/quickstart-api-gating.md. This is a complete Program.cs, so it is this project's entry point.
using AsiBackbone.AspNetCore.DependencyInjection;
using AsiBackbone.AspNetCore.Endpoints;
using AsiBackbone.Core.Actors;
using AsiBackbone.Core.Audit;
using AsiBackbone.Core.Constraints;
using AsiBackbone.Core.Decisions;
using AsiBackbone.Core.Evaluation;
using AsiBackbone.Storage.InMemory.Audit;

// Begin example docs/articles/quickstart-api-gating.md:1
// using AsiBackbone.AspNetCore.DependencyInjection;
// using AsiBackbone.AspNetCore.Endpoints;
// using AsiBackbone.Core.Actors;
// using AsiBackbone.Core.Audit;
// using AsiBackbone.Core.Constraints;
// using AsiBackbone.Core.Decisions;
// using AsiBackbone.Core.Evaluation;
// using AsiBackbone.Storage.InMemory.Audit;
WebApplicationBuilder builder = WebApplication.CreateBuilder(args);

// Registers the ASP.NET Core adapter layer.
// This does not register authentication, persistence, policy rules, or endpoints for you.
builder.Services.AddAsiBackboneAspNetCore();

// In-memory storage is useful for a first run, tests, and samples.
// It is not durable production audit storage.
builder.Services.AddSingleton<InMemoryAuditLedger>();
builder.Services.AddSingleton<IDecisionReceiptSink>(serviceProvider =>
    serviceProvider.GetRequiredService<InMemoryAuditLedger>());

// Register one host-owned rule. In real applications, this is where your policy rules begin.
builder.Services.AddSingleton<IGovernanceConstraint<GovernanceEvaluationContext>, AllowedRegionConstraint>();

// Register the Core evaluator. It composes constraint results into a GovernanceDecision.
builder.Services.AddSingleton<IGovernancePolicyEvaluator<GovernanceEvaluationContext>>(serviceProvider =>
    DefaultGovernancePolicyEvaluator.CreateBuilder<GovernanceEvaluationContext>()
        .AddConstraints(serviceProvider.GetServices<IGovernanceConstraint<GovernanceEvaluationContext>>())
        .WithOptions(new GovernancePolicyOptions
        {
            // For real API gating, fail closed if the host expected constraints but none were registered.
            DenyWhenNoConstraints = true,

            // 3.x defaults eligible ordinary constraint exceptions to denied GovernanceDecision results
            // with stable reason codes. Set false only when the host intentionally wants exceptions
            // to propagate to an existing exception, transaction, retry, telemetry, or incident path.
            TreatConstraintExceptionAsDenial = true
        })
        .Build());

WebApplication app = builder.Build();

app.MapGet("/", () => Results.Redirect("/api/audit"));

app.MapPost("/api/orders/{region}/approve", async (
    string region,
    HttpContext httpContext,
    IGovernancePolicyEvaluator<GovernanceEvaluationContext> evaluator,
    IDecisionReceiptSink auditSink,
    CancellationToken cancellationToken) =>
{
    const string operationName = "orders.approve";

    // The evaluation context is the small set of safe facts the policy rule needs.
    // Avoid putting secrets, tokens, request bodies, cookies, or unnecessary PII here.
    var metadata = new Dictionary<string, string>(StringComparer.Ordinal)
    {
        ["operation"] = operationName,
        ["region"] = region,
        ["risk"] = "routine-api-write"
    };

    var context = new GovernanceEvaluationContext(
        correlationId: httpContext.TraceIdentifier,
        policyVersion: "quickstart-policy-v1",
        policyHash: "quickstart-policy-hash-v1",
        metadata: metadata);

    GovernanceDecision decision = await evaluator
        .EvaluateAsync(context, cancellationToken)
        .ConfigureAwait(false);

    var actor = GovernanceActorContext.Human(
        actorId: "quickstart-user",
        displayName: "Quickstart API caller");

    // Decision receipt records the decision context whether the request is allowed or denied.
    DecisionReceipt receipt = DecisionReceipt.FromDecision(
        actor,
        operationName,
        decision,
        metadata: context.Metadata);

    await auditSink.WriteAsync(receipt, cancellationToken).ConfigureAwait(false);

    if (!decision.CanProceed)
    {
        return Results.Json(
            new
            {
                allowed = false,
                decision = decision.Outcome.ToString(),
                decision.ReasonCodes,
                decision.CorrelationId,
                auditEventId = receipt.EventId
            },
            statusCode: StatusCodes.Status403Forbidden);
    }

    // This is where the real application would perform the protected operation.
    // AsiBackbone does not execute the operation; it gates and records the decision before execution.
    return Results.Ok(new
    {
        allowed = true,
        message = "Order approval would run here after governance evaluation.",
        decision = decision.Outcome.ToString(),
        decision.CorrelationId,
        auditEventId = receipt.EventId
    });
})
// Endpoint metadata gives the route a governance identity for later middleware-based orchestration.
// In this first-run sample, the handler performs the gate explicitly so every step is visible.
.WithDisplayName("orders.approve")
.MarkGovernancePolicy(typeof(OrderApprovalPolicy))
.EmitGovernanceAudit();

app.MapGet("/api/audit", (InMemoryAuditLedger auditLedger) => Results.Ok(auditLedger.Records));

app.MapGet("/api/audit/{correlationId}", (
    string correlationId,
    InMemoryAuditLedger auditLedger) => Results.Ok(auditLedger.GetByCorrelationId(correlationId)));

app.Run();

// Marker type used by endpoint metadata. The host decides what policy marker names mean.
internal sealed class OrderApprovalPolicy
{
}

// A single simple rule: allow normal regions, deny the intentionally blocked region.
internal sealed class AllowedRegionConstraint : IGovernanceConstraint<GovernanceEvaluationContext>
{
    public string Name => "quickstart.region.allowed";

    public ValueTask<ConstraintEvaluationResult> EvaluateAsync(
        GovernanceEvaluationContext context,
        CancellationToken cancellationToken = default)
    {
        cancellationToken.ThrowIfCancellationRequested();

        bool hasRegion = context.Metadata.TryGetValue("region", out string? region)
            && !string.IsNullOrWhiteSpace(region);

        if (!hasRegion)
        {
            return ValueTask.FromResult(ConstraintEvaluationResult.Deny(
                "quickstart.region.missing",
                "A region is required before this API operation can continue."));
        }

        if (string.Equals(region, "blocked", StringComparison.OrdinalIgnoreCase))
        {
            return ValueTask.FromResult(ConstraintEvaluationResult.Deny(
                "quickstart.region.blocked",
                "This sample blocks the requested region before the endpoint performs work."));
        }

        return ValueTask.FromResult(ConstraintEvaluationResult.Allow());
    }
}
// End example
