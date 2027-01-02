using AsiBackbone.AspNetCore.DependencyInjection;
using AsiBackbone.Core.Actors;
using AsiBackbone.Core.Audit;
using AsiBackbone.Core.Constraints;
using AsiBackbone.Core.Decisions;
using AsiBackbone.Core.Evaluation;
using AsiBackbone.Storage.InMemory.Audit;

namespace AsiBackbone.Samples.DocumentationExamples;

// Code from README.md.
internal static class ReadmeExamples
{
    internal static void FirstCodePath(WebApplicationBuilder builder, WebApplication app)
    {
        // Begin example README.md:1
        // Registration: Core evaluator + one host-owned rule + local in-memory decision receipt sink.
        builder.Services.AddAsiBackboneAspNetCore();
        builder.Services.AddSingleton<InMemoryAuditLedger>();
        builder.Services.AddSingleton<IDecisionReceiptSink>(sp =>
            sp.GetRequiredService<InMemoryAuditLedger>());
        builder.Services.AddSingleton<IGovernanceConstraint<GovernanceEvaluationContext>, AllowedRegionConstraint>();
        builder.Services.AddSingleton<IGovernancePolicyEvaluator<GovernanceEvaluationContext>>(sp =>
            DefaultGovernancePolicyEvaluator.CreateBuilder<GovernanceEvaluationContext>()
                .AddConstraints(sp.GetServices<IGovernanceConstraint<GovernanceEvaluationContext>>())
                .WithOptions(new GovernancePolicyOptions())
                .Build());

        app.MapPost("/api/orders/{region}/approve", async (
            string region,
            HttpContext httpContext,
            IGovernancePolicyEvaluator<GovernanceEvaluationContext> evaluator,
            IDecisionReceiptSink auditSink,
            CancellationToken cancellationToken) =>
        {
            var metadata = new Dictionary<string, string>(StringComparer.Ordinal)
            {
                ["operation"] = "orders.approve",
                ["region"] = region,
                ["risk"] = "routine-api-write"
            };

            var context = new GovernanceEvaluationContext(
                correlationId: httpContext.TraceIdentifier,
                policyVersion: "policy-v1",
                policyHash: "policy-hash-v1",
                metadata: metadata);

            GovernanceDecision decision = await evaluator.EvaluateAsync(context, cancellationToken);

            DecisionReceipt receipt = DecisionReceipt.FromDecision(
                GovernanceActorContext.Human("example-user", "Example User"),
                operationName: "orders.approve",
                decision,
                metadata: context.Metadata);

            await auditSink.WriteAsync(receipt, cancellationToken);
            if (!decision.CanProceed)
            {
                return Results.Json(new
                {
                    allowed = false,
                    decision = decision.Outcome.ToString(),
                    decision.ReasonCodes,
                    auditEventId = receipt.EventId
                }, statusCode: StatusCodes.Status403Forbidden);
            }

            // Host-owned execution starts here. AsiBackbone does not approve the order itself.
            return Results.Ok(new
            {
                allowed = true,
                message = "Host order approval would run after this governance decision.",
                auditEventId = receipt.EventId
            });
        });
        // End example
    }
}
