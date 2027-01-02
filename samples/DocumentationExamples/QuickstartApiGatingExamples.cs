using AsiBackbone.AspNetCore.Endpoints;

namespace AsiBackbone.Samples.DocumentationExamples;

// Code from docs/articles/quickstart-api-gating.md. Program.cs holds its first example.
internal static class QuickstartApiGatingExamples
{
    internal static void AttachEndpointMetadata(RouteHandlerBuilder endpoint)
    {
        endpoint
        // Begin example docs/articles/quickstart-api-gating.md:2
        .MarkGovernancePolicy(typeof(OrderApprovalPolicy))
        .EmitGovernanceAudit();
        // End example
    }
}
