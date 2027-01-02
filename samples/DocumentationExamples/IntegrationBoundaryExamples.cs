using AsiBackbone.AspNetCore.Acknowledgments;
using AsiBackbone.AspNetCore.Correlation;
using AsiBackbone.AspNetCore.DependencyInjection;
using AsiBackbone.AspNetCore.Results;
using AsiBackbone.Core.Actors;
using AsiBackbone.Core.Audit;
using AsiBackbone.Core.Decisions;
using AsiBackbone.DependencyInjection;
using AsiBackbone.EntityFrameworkCore;

namespace AsiBackbone.Samples.DocumentationExamples;

// Code from docs/articles/aspnetcore-integration-boundary.md.
internal static class IntegrationBoundaryExamples
{
    internal static void RegisterAspNetCore(WebApplicationBuilder builder)
    {
        // Begin example docs/articles/aspnetcore-integration-boundary.md:1
        // using AsiBackbone.AspNetCore.DependencyInjection;
        builder.Services.AddAsiBackboneAspNetCore();
        // End example
    }

    internal static void ConfigureCorrelation(WebApplicationBuilder builder)
    {
        // Begin example docs/articles/aspnetcore-integration-boundary.md:2
        builder.Services.AddAsiBackboneAspNetCore(options =>
        {
            options.IncludeRouteValues = true;
            options.IncludeEndpointMetadata = true;
            options.IncludeRequestMethod = true;
            options.IncludeRequestPath = false;
            options.TrustInboundCorrelationIdHeaders = true;
            options.CorrelationIdHeaderNames = ["X-Correlation-ID", "X-Request-ID"];
        });
        // End example
    }

    internal static void RegisterProviders(WebApplicationBuilder builder)
    {
        // Begin example docs/articles/aspnetcore-integration-boundary.md:3
        builder.Services.AddAsiBackbone(backbone =>
        {
            backbone.UseEfCoreAuditLedger<ApplicationDbContext>();
            backbone.UseEfCoreGovernanceOutbox<ApplicationDbContext>();
        });
        // End example
    }

    internal static void CreateReceipt(IHttpGovernanceRequestCorrelationResolver correlationResolver, GovernanceActorContext actor, GovernanceDecision decision)
    {
        // Begin example docs/articles/aspnetcore-integration-boundary.md:4
        // using AsiBackbone.AspNetCore.Correlation;
        // using AsiBackbone.Core.Audit;
        GovernanceHttpRequestCorrelation correlation = correlationResolver.ResolveRequestCorrelation();

        DecisionReceipt receipt = correlation.CreateDecisionReceipt(
            actor,
            "ApproveWidget",
            decision);
        // End example
    }

    internal static IResult MapDecision()
    {
        // Begin example docs/articles/aspnetcore-integration-boundary.md:5
        // using AsiBackbone.AspNetCore.Results;
        // using AsiBackbone.Core.Decisions;
        GovernanceDecision decision = GovernanceDecision.Deny(
            "policy.denied",
            "Internal policy detail for audit only.",
            correlationId: "request-123");

        return decision.ToHttpResult();
        // End example
    }

    internal static IResult MapDecisionWithDetails(GovernanceDecision decision)
    {
        // Begin example docs/articles/aspnetcore-integration-boundary.md:6
        // using AsiBackbone.AspNetCore.Results;
        GovernanceHttpResultMappingOptions mappingOptions = new()
        {
            IncludeReasonMessages = true,
            IncludeTraceId = true,
            IncludePolicyMetadata = true,
        };

        return decision.ToHttpResult(mappingOptions);
        // End example
    }

    internal static void CreateChallenge(IAcknowledgmentChallengeService acknowledgmentChallengeService, GovernanceActorContext actor)
    {
        // Begin example docs/articles/aspnetcore-integration-boundary.md:7
        // using AsiBackbone.AspNetCore.Acknowledgments;
        // using AsiBackbone.Core.Decisions;
        GovernanceDecision decision = GovernanceDecision.RequireAcknowledgment(
            "risk.high",
            "Manual acknowledgment is required before execution.",
            correlationId: "request-123");

        AcknowledgmentChallenge challenge = acknowledgmentChallengeService.CreateChallenge(
            actor,
            "PublishEpisode",
            decision);
        // End example
    }

    internal static void HandleResponse(IAcknowledgmentChallengeService acknowledgmentChallengeService, AcknowledgmentChallenge challenge, GovernanceActorContext actor)
    {
        // Begin example docs/articles/aspnetcore-integration-boundary.md:8
        AcknowledgmentChallengeResult result = acknowledgmentChallengeService.HandleResponse(
            challenge,
            actor,
            new AcknowledgmentChallengeRequest
            {
                HandshakeId = challenge.HandshakeId,
                AcknowledgmentCode = challenge.RequiredAcknowledgmentCode,
                Acknowledged = true,
            });
        // End example
    }
}
