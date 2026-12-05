![AsiBackbone icon](https://raw.githubusercontent.com/AsiBackbone/AsiBackbone/main/docs/images/social-preview.png)

# AsiBackbone (Accountable Systems Infrastructure)

> `7.5.7` is the current stable release on `main`.
>
> `7.5.7` adds bounded enforcing OWASP ZAP DAST coverage, adopts the organization release-signing policy and NuGet.org repository-signature validation, hardens Content Security Policy validation, and services GitHub Actions while preserving public APIs and durable contracts. See the [7.5.7 release notes](docs/articles/release-notes-757.md); consumers moving from `6.x` must still follow the [6.x to 7.0 upgrade guide](docs/articles/upgrade-600-to-700.md).

[![CI](https://github.com/AsiBackbone/AsiBackbone/actions/workflows/ci.yml/badge.svg)](https://github.com/AsiBackbone/AsiBackbone/actions/workflows/ci.yml)
[![Line Coverage Gate](https://img.shields.io/badge/line%20coverage%20gate-75%25-brightgreen)](https://asibackbone.github.io/AsiBackbone/coverage/index.html)
[![Core Branch Coverage Gate](https://img.shields.io/badge/core%20branch%20gate-90%25-brightgreen)](https://asibackbone.github.io/AsiBackbone/coverage/core/index.html)
[![OpenSSF Best Practices](https://www.bestpractices.dev/projects/13630/badge)](https://www.bestpractices.dev/projects/13630)
[![OpenSSF Scorecard](https://api.scorecard.dev/projects/github.com/AsiBackbone/AsiBackbone/badge)](https://scorecard.dev/viewer/?uri=github.com/AsiBackbone/AsiBackbone)
[![Documentation](https://github.com/AsiBackbone/AsiBackbone/actions/workflows/publish-docs.yml/badge.svg)](https://github.com/AsiBackbone/AsiBackbone/actions/workflows/publish-docs.yml)
[![Docs](https://img.shields.io/badge/docs-GitHub%20Pages-blue)](https://asibackbone.github.io/AsiBackbone/)
[![.NET](https://img.shields.io/badge/.NET-10.0-purple)](https://dotnet.microsoft.com/)
[![License](https://img.shields.io/badge/license-MIT-blue)](LICENSE.txt)
[![Security Policy](https://img.shields.io/badge/security-policy-blue)](SECURITY.md)
[![GitHub Release](https://img.shields.io/github/v/release/AsiBackbone/AsiBackbone?sort=semver&display_name=tag&label=release)](https://github.com/AsiBackbone/AsiBackbone/releases)
[![NuGet](https://img.shields.io/nuget/v/AsiBackbone.Core?label=NuGet)](https://www.nuget.org/packages/AsiBackbone.Core)
[![NuGet Downloads](https://img.shields.io/nuget/dt/AsiBackbone.Core?label=downloads)](https://www.nuget.org/packages/AsiBackbone.Core)
[![Zenodo DOI](https://img.shields.io/badge/DOI-10.5281%2Fzenodo.20546032-blue)](https://doi.org/10.5281/zenodo.20546032)

**AsiBackbone helps .NET applications check the rules before they act and preserve the reasoning behind the decision.**

> AI may provide the intellect. AsiBackbone provides the accountable spine.

AsiBackbone is the implementation package family for Accountable Systems Infrastructure (stable `7.5.x`).

## What AsiBackbone does

AsiBackbone is a .NET toolkit that helps applications decide whether a consequential action should happen, and keep a record of why.

Think about software that can issue refunds, delete accounts, export customer data, or let an AI assistant use tools. Knowing who is making the request is only part of the problem. The application may also need to ask:

- Is this particular action allowed under the current rules?
- Does someone need to acknowledge it before it proceeds?
- If another service performs it later, how narrowly should its permission be limited?
- What evidence should we keep to explain the decision?

AsiBackbone helps developers put those checks into a consistent flow before the application acts.

### A simple example

An AI support assistant proposes a refund. Instead of letting the assistant call the payment system directly, the application checks its policies: a small refund might proceed, a larger one might require human acknowledgment, and an invalid refund might be denied.

AsiBackbone helps structure that decision and its evidence. The application, not AsiBackbone and not the AI, still performs the payment operation.

### How it fits into an application

| Layer | What it decides |
| --- | --- |
| Authentication | Who you are. |
| Authorization | What you may access or do. |
| AsiBackbone | Whether a particular consequential action should proceed now, under which conditions, and with what evidence. |

For ASP.NET Core developers, the `AsiBackbone.AspNetCore` integration package lets you declare governance requirements on endpoints while middleware coordinates the checks. See [ASP.NET Core Endpoint Governance](https://asibackbone.github.io/AsiBackbone/articles/aspnetcore-endpoint-governance.html).

AsiBackbone is not a replacement for authentication, a payment processor, an AI model, or an automatic compliance solution. It helps organize the decision boundary around those systems. See [Project Boundaries and Non-Claims](https://asibackbone.github.io/AsiBackbone/articles/project-boundaries.html).

### Why use it

The value is consistency. Rather than scattering approval checks, policy decisions, and audit handling throughout an application, developers get a shared structure for consequential operations.

## Documentation ownership

`AsiBackbone/AsiBackbone` is the source of truth for the concrete product: package installation and configuration, public APIs and type behavior, runtime semantics, integration boundaries, security posture, operations, compatibility, releases, and maintainer evidence.

For organization-level concepts, architecture education, terminology lineage, tutorials, comparisons, tradeoffs, labs, and general governed-execution teaching, use [AsiBackbone Learning](https://asibackbone.github.io/Learning/) and its [source repository](https://github.com/AsiBackbone/Learning) as the canonical educational source. Learning does not define or override released AsiBackbone package, API, configuration, or runtime behavior.

See the [cross-repository documentation ownership contract](docs/articles/documentation-ownership.md) for the full routing matrix.

---

## The practical problem

Most software can tell you *what* happened. Far less can show that an action was evaluated before it executed: which rules shaped the decision, which policy version applied, whether acknowledgment was required, how follow-on authority was scoped, and where the host took responsibility for execution.

AsiBackbone is a .NET package family for that decision boundary. It helps a host application build safe policy context, evaluate constraints, return a structured decision, preserve a decision receipt, optionally scope continuation, and then let the host decide whether and how to execute.

**Is it a good fit?** Consider AsiBackbone when a consequential host-owned action needs policy provenance, acknowledgment, scoped continuation authority, or durable decision evidence. Prefer ordinary framework authorization, application services, and logs when the action is low risk and those simpler boundaries already provide the evidence you need. See [Adoption and Target Use Cases](https://asibackbone.github.io/AsiBackbone/articles/use-cases.html) for the detailed product-fit and simpler-design guidance.

## Five-minute evaluator path

Want to see one policy-as-code decision allow an operation and block another before you read about the package family? With .NET SDK 10.0.400 or a later 10.0.4xx patch installed (pinned in `global.json`):

```bash
git clone https://github.com/AsiBackbone/AsiBackbone.git
cd AsiBackbone
dotnet run samples/FiveMinuteEvaluator/evaluate.cs
```

The single-file app restores the published `AsiBackbone.Core` package, registers one host-owned rule, and evaluates the same `orders.approve` request for two regions. The output looks like this (receipt IDs omitted):

```text
orders.approve in US-LA
  Outcome:        Allowed
  Reasons:        (none)
  Host executed:  yes

orders.approve in EU-DE
  Outcome:        Denied
  Reasons:        orders.region.not-allowed
  Host executed:  no

Host executions: 1 of 2. The blocked request never reached host code.
```

Look for one thing: AsiBackbone returns a decision and a decision receipt, and the host's own code runs only when `decision.CanProceed` is true. The evaluator uses one package and no web host, database, or signing. It is a way to evaluate the approach, not a starting point for adoption. When you're ready to adopt, use [First 15 Minutes: Standard API Gating](https://asibackbone.github.io/AsiBackbone/articles/quickstart-api-gating.html).

If something in this path was unclear or failed, ask in [Q&A](https://github.com/orgs/AsiBackbone/discussions/categories/q-a).

## Implementation-first mental model

A normal API adoption path looks like this:

```text
HTTP request
  -> host builds safe evaluation context
  -> host-owned rules evaluate the request
  -> AsiBackbone returns a GovernanceDecision
  -> host writes a decision receipt
  -> host continues only when decision.CanProceed is true
```

Use plain engineering translations first:

| Term | Practical meaning |
| --- | --- |
| Policy decision pipeline | Rules evaluate request facts and return a structured decision. |
| Decision receipt | Record of a decision, its outcome, and its reasons. |
| Acknowledgment | Confirmation before a risky operation. |
| Capability grant | Short-lived scoped permission. |
| Outbox | Durable records awaiting reliable delivery. |
| OpenTelemetry projection | Optional traces/metrics projection after local records exist. |
| Host-owned execution | The application code that performs or refuses the protected operation. |

## First code path

The snippet below is an intentionally small README slice, not a complete `Program.cs`. It shows the primary governance path: build safe context, evaluate policy, write decision receipt, and let the host execute only after the decision allows it. The full compile-ready walkthrough lives in [First 15 Minutes: Standard API Gating](https://asibackbone.github.io/AsiBackbone/articles/quickstart-api-gating.html).

> Note: it is recommended in production environments that reason codes stay in decision receipt rather than client responses

```csharp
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
```

The `4.x` evaluator defaults are intentionally fail-closed for governed surfaces: empty policy structures deny, eligible ordinary constraint exceptions deny with `asibackbone.policy.constraint_exception`, and threat-contributor exceptions deny. Set `TreatConstraintExceptionAsDenial = false` only when a host intentionally wants fail-fast exception propagation through its own exception, transaction, retry, telemetry, or incident-response boundary.

For production-style hosts, add durable audit/outbox persistence, signing or verification, DLP/classification, provider emission, and operational monitoring only where the host has explicitly chosen and configured those boundaries.

## Package family

Stable `7.x` package family. The current release is `7.5.7`.

`7.5.7` adds bounded enforcing OWASP ZAP DAST coverage, adopts the organization
release-signing policy and NuGet.org repository-signature validation, hardens
Content Security Policy validation, and services GitHub Actions without
changing public APIs, durable contracts, or runtime decision behavior. The
`7.5.0` release added compatible Core context and decision-copy APIs for request
trace correlation. The `7.4` minor
release added production public-key signature verification and durable EF Core
capability-grant replay protection, building on the signed capability grants
introduced in `7.3`. Package IDs, the `net10.0` target, canonical wire values,
and binary assembly identity `7.0.0.0` are unchanged.

Consumers upgrading from `6.x` must follow the [6.x to 7.0 upgrade guide](https://github.com/AsiBackbone/AsiBackbone/blob/main/docs/articles/upgrade-600-to-700.md). Hosts must preserve actor identity across both acknowledgment-challenge legs and remap persisted numeric DLP enum values.

| Package | Version | Downloads | Role |
| --- | --- | --- | --- |
| `AsiBackbone.Core` | [![NuGet](https://img.shields.io/nuget/v/AsiBackbone.Core)](https://www.nuget.org/packages/AsiBackbone.Core) | [![NuGet Downloads](https://img.shields.io/nuget/dt/AsiBackbone.Core?label=downloads)](https://www.nuget.org/packages/AsiBackbone.Core) | Framework-neutral governance primitives: decisions, constraints, threat-model contributor hooks, acknowledgments, decision receipt, lifecycle events, governed execution receipts, capability grants and their signed capability grant token transport encoding, explicit capability-grant validation profiles and proof trust pinning, durable outbox contracts, provider-neutral emission contracts, DLP/classification policy primitives, signing-ready metadata, canonical hashing/signing seams, verification-policy primitives, policy evaluator options, metadata budget helpers, and builder-style decision receipt construction. |
| `AsiBackbone.DependencyInjection` | [![NuGet](https://img.shields.io/nuget/v/AsiBackbone.DependencyInjection)](https://www.nuget.org/packages/AsiBackbone.DependencyInjection) | [![NuGet Downloads](https://img.shields.io/nuget/dt/AsiBackbone.DependencyInjection?label=downloads)](https://www.nuget.org/packages/AsiBackbone.DependencyInjection) | Explicit `AddAsiBackbone(...)` builder facade for coordinating host-selected provider registrations without making Core own infrastructure. |
| `AsiBackbone.Storage.InMemory` | [![NuGet](https://img.shields.io/nuget/v/AsiBackbone.Storage.InMemory)](https://www.nuget.org/packages/AsiBackbone.Storage.InMemory) | [![NuGet Downloads](https://img.shields.io/nuget/dt/AsiBackbone.Storage.InMemory?label=downloads)](https://www.nuget.org/packages/AsiBackbone.Storage.InMemory) | Non-durable in-memory storage helpers for tests, samples, local validation, lifecycle events, and outbox proof paths. |
| `AsiBackbone.EntityFrameworkCore` | [![NuGet](https://img.shields.io/nuget/v/AsiBackbone.EntityFrameworkCore)](https://www.nuget.org/packages/AsiBackbone.EntityFrameworkCore) | [![NuGet Downloads](https://img.shields.io/nuget/dt/AsiBackbone.EntityFrameworkCore?label=downloads)](https://www.nuget.org/packages/AsiBackbone.EntityFrameworkCore) | EF Core model configuration and host-owned persistence for audit ledger, acknowledgments, lifecycle events, JSON metadata storage, and outbox records. |
| `AsiBackbone.AspNetCore` | [![NuGet](https://img.shields.io/nuget/v/AsiBackbone.AspNetCore)](https://www.nuget.org/packages/AsiBackbone.AspNetCore) | [![NuGet Downloads](https://img.shields.io/nuget/dt/AsiBackbone.AspNetCore?label=downloads)](https://www.nuget.org/packages/AsiBackbone.AspNetCore) | ASP.NET Core host adapters for actor context, conservative actor-type claim mapping, request correlation, audit enrichment, HTTP result mapping, acknowledgment challenge flows, endpoint governance, endpoint metadata mode, strict-governance profile helpers, endpoint fast-abort metadata, and hosted outbox drain integration. |
| `AsiBackbone.Testing` | [![NuGet](https://img.shields.io/nuget/v/AsiBackbone.Testing)](https://www.nuget.org/packages/AsiBackbone.Testing) | [![NuGet Downloads](https://img.shields.io/nuget/dt/AsiBackbone.Testing?label=downloads)](https://www.nuget.org/packages/AsiBackbone.Testing) | Test-only harness helpers for deterministic endpoint governance, policy results, capability validation, in-memory audit inspection, non-durable outbox storage, and no-signature signing seams. |
| `AsiBackbone.Templates` | [![NuGet](https://img.shields.io/nuget/v/AsiBackbone.Templates)](https://www.nuget.org/packages/AsiBackbone.Templates) | [![NuGet Downloads](https://img.shields.io/nuget/dt/AsiBackbone.Templates?label=downloads)](https://www.nuget.org/packages/AsiBackbone.Templates) | `dotnet new` templates for generating governed ASP.NET Core host scaffolds with endpoint governance, sample policies, local in-memory audit inspection, analyzers, and README guidance. |
| `AsiBackbone.Analyzers` | [![NuGet](https://img.shields.io/nuget/v/AsiBackbone.Analyzers)](https://www.nuget.org/packages/AsiBackbone.Analyzers) | [![NuGet Downloads](https://img.shields.io/nuget/dt/AsiBackbone.Analyzers?label=downloads)](https://www.nuget.org/packages/AsiBackbone.Analyzers) | Roslyn analyzer safety rails for governance persistence and continuation flows. |
| `AsiBackbone.OpenTelemetry` | [![NuGet](https://img.shields.io/nuget/v/AsiBackbone.OpenTelemetry)](https://www.nuget.org/packages/AsiBackbone.OpenTelemetry) | [![NuGet Downloads](https://img.shields.io/nuget/dt/AsiBackbone.OpenTelemetry?label=downloads)](https://www.nuget.org/packages/AsiBackbone.OpenTelemetry) | Released OpenTelemetry governance emission provider that projects provider-neutral envelopes into .NET diagnostics. |
| `AsiBackbone.Signing.LocalDevelopment` | [![NuGet](https://img.shields.io/nuget/v/AsiBackbone.Signing.LocalDevelopment)](https://www.nuget.org/packages/AsiBackbone.Signing.LocalDevelopment) | [![NuGet Downloads](https://img.shields.io/nuget/dt/AsiBackbone.Signing.LocalDevelopment?label=downloads)](https://www.nuget.org/packages/AsiBackbone.Signing.LocalDevelopment) | Local-development signing and verification for tests, samples, and wiring proof paths only. Not for production key custody. |
| `AsiBackbone.Signing.ManagedKey` | [![NuGet](https://img.shields.io/nuget/v/AsiBackbone.Signing.ManagedKey)](https://www.nuget.org/packages/AsiBackbone.Signing.ManagedKey) | [![NuGet Downloads](https://img.shields.io/nuget/dt/AsiBackbone.Signing.ManagedKey?label=downloads)](https://www.nuget.org/packages/AsiBackbone.Signing.ManagedKey) | Provider-neutral managed-key signing adapter boundary. The host supplies the actual managed-key client, credentials, key operations, verification path, monitoring, and operational policy. Production-oriented registration fails closed by default when signing cannot complete. |

Runtime decision-receipt signing remains provider-neutral through `AsiBackbone.Signing.ManagedKey`. AsiBackbone does not ship first-party Azure Key Vault, AWS KMS, GCP Cloud KMS, HSM, certificate-store, enterprise KMS, or production-style signing sample-host implementations. Future Event Hubs, Purview, gateway, robotics, immutable-storage, or other non-signing provider packages are not part of the stable contract unless separately reviewed and released.

## Supported target framework

Stable `7.x` packages intentionally target `net10.0`. Consumers should plan on a .NET 10 SDK/runtime or later for the current package line.

The project is not multi-targeting .NET 8 for `7.x`. That is an explicit adoption decision, not a defect workaround. The current package family uses a single repository-wide `TargetFramework` of `net10.0`, the EF Core integration is aligned with centrally managed EF Core `10.0.x` dependencies, and backporting the full package, analyzer, template, CI, packaging, and smoke-test surface would add compatibility overhead for a short-lived adoption window.

If meaningful external consumer demand appears, additional TFM support can be reconsidered in a later release with CI, packaging validation, analyzer compatibility, template smoke tests, and documentation updated together. See the [Target Framework Support Decision Record](https://github.com/AsiBackbone/AsiBackbone/blob/main/docs/articles/target-framework-support.md).

## Choose your path

Use the organization as one connected path; each repository has a distinct job:

| If you want to... | Use | Role |
| --- | --- | --- |
| Learn the pattern | [AsiBackbone Learning](https://asibackbone.github.io/Learning/) | Concepts, tutorials, labs, comparisons, and tradeoffs, including when the pattern is unnecessary. Needs no AsiBackbone package. |
| Start a secure application | [NetCoreApplicationTemplate](https://github.com/AsiBackbone/NetCoreApplicationTemplate) | A secure-by-default ASP.NET Core application baseline to evaluate or adapt, with or without AsiBackbone. |
| See the pieces running together | [ReferenceApplication](https://github.com/AsiBackbone/ReferenceApplication) | The stable integration example, not a product: an NCAT-generated host that adopts AsiBackbone governance (stable `1.x`). |
| Adopt the packages | This repository | Package behavior, APIs, compatibility, and the [implementation-first path](https://asibackbone.github.io/AsiBackbone/articles/implementation-first-adoption.html). Install only the `AsiBackbone.*` packages your host needs, and validate one low-risk governed operation before expanding. |

Already evaluating or using the project? See the public [adopter registry](ADOPTERS.md)
and use its report form to share permission-based adoption evidence or feedback.

## Start here

For **implementation-first adoption**:

- [Implementation-First Adoption Path](https://asibackbone.github.io/AsiBackbone/articles/implementation-first-adoption.html) — plain engineering translations and the recommended first reading path.
- [First 15 Minutes: Standard API Gating](https://asibackbone.github.io/AsiBackbone/articles/quickstart-api-gating.html)
- [AddAsiBackbone Builder Facade](https://asibackbone.github.io/AsiBackbone/articles/add-asibackbone-builder-facade.html)
- [dotnet new Templates](https://asibackbone.github.io/AsiBackbone/articles/templates.html)
- [Target Framework Support Decision Record](https://github.com/AsiBackbone/AsiBackbone/blob/main/docs/articles/target-framework-support.md)
- [Reference Deployment: Plain ASP.NET Core Host Evidence](https://asibackbone.github.io/AsiBackbone/articles/reference-deployment.html)
- [Testing Harness](https://asibackbone.github.io/AsiBackbone/articles/testing-harness.html)
- [Strict Governance Profile](https://asibackbone.github.io/AsiBackbone/articles/strict-governance-profile.html)
- [Threat Model Contributors](https://asibackbone.github.io/AsiBackbone/articles/threat-model-contributors.html)
- [Project Boundaries and Non-Claims](https://asibackbone.github.io/AsiBackbone/articles/project-boundaries.html)
- [Terminology Map](https://asibackbone.github.io/AsiBackbone/articles/terminology-map.html)
- [Progressive Adoption Ladder](https://asibackbone.github.io/AsiBackbone/articles/progressive-adoption.html)
- [Production Managed-Key Integration Guide](https://asibackbone.github.io/AsiBackbone/articles/production-managed-key-integration.html)

For **optional conceptual background**:

- [Intent to Execution: An Accountability Pattern](https://asibackbone.github.io/AsiBackbone/articles/intent-to-execution-pattern.html)
- [Core Governance Flow Diagrams](https://asibackbone.github.io/AsiBackbone/articles/core-governance-flow-diagrams.html)
- [ASI Backbone Concept Synopsis](https://asibackbone.github.io/AsiBackbone/articles/asi-backbone-concept.html)
- [Acknowledgment Workflow](https://asibackbone.github.io/AsiBackbone/articles/dynamic-liability-handshake.html)
- [Core Domain Language](https://asibackbone.github.io/AsiBackbone/articles/core-domain-language.html)
- [Host-Owned Execution Enforcement](https://asibackbone.github.io/AsiBackbone/articles/host-owned-execution-enforcement.html)

The full, categorized documentation set lives at the [documentation site](https://asibackbone.github.io/AsiBackbone/).

## Current status

The current stable release is `7.5.7`. It adds bounded enforcing OWASP ZAP DAST coverage, adopts the organization release-signing policy and NuGet.org repository-signature validation, hardens Content Security Policy validation, and services GitHub Actions while preserving public APIs, durable schemas, canonical wire values, package IDs, the `net10.0` target, and runtime decision behavior.

Managed assemblies retain binary identity `7.0.0.0` throughout the compatible `7.x` line.

The stable API contract is documented in [API Compatibility and SemVer](https://github.com/AsiBackbone/AsiBackbone/blob/main/docs/articles/api-compatibility-and-semver.md).
The release is described in [7.5.7 Release Notes](https://github.com/AsiBackbone/AsiBackbone/blob/main/docs/articles/release-notes-757.md); the preceding maintenance patch is described in [7.5.6 Release Notes](https://github.com/AsiBackbone/AsiBackbone/blob/main/docs/articles/release-notes-756.md).
Consumer verification evidence is recorded in the [7.5.7 Consumer Verification Guide](https://github.com/AsiBackbone/AsiBackbone/blob/main/docs/articles/consumer-verification-757.md).
Consumers moving from the previous stable line must follow the [6.x to 7.0 upgrade guide](https://github.com/AsiBackbone/AsiBackbone/blob/main/docs/articles/upgrade-600-to-700.md).
[Major Version History and Upgrade Cost](https://github.com/AsiBackbone/AsiBackbone/blob/main/docs/articles/major-version-history.md) explains why each major version since `1.x` was necessary and what each upgrade costs.
Earlier release records remain available for historical traceability.

## Feedback that helps most now

AsiBackbone provides stable packages targeting `net10.0`. It returns governance decisions and receipts; the host keeps execution ownership. It does not certify compliance or make an application secure on its own, and ordinary framework authorization is often the simpler design (see [Project Boundaries and Non-Claims](https://asibackbone.github.io/AsiBackbone/articles/project-boundaries.html)).

At this stage, the most useful feedback is from people evaluating the package family for the first time: steps that were unclear or failed, packages or examples that would make evaluation easier, and applications where the approach does not fit.

| Discussion category | Question to answer |
| --- | --- |
| [Q&A](https://github.com/orgs/AsiBackbone/discussions/categories/q-a) | What is unclear or fails in the five-minute evaluator path or the First 15 Minutes walkthrough? |
| [Ideas](https://github.com/orgs/AsiBackbone/discussions/categories/ideas) | Which package or example would make evaluation easier? |
| [Architecture & Integration](https://github.com/orgs/AsiBackbone/discussions/categories/architecture-integration) | Where would this policy-as-code and host-owned-execution approach not fit your application? |

Name `AsiBackbone/AsiBackbone` in the discussion when it is specific to this repository. For a reproducible bug, a focused feature request, or a documentation change, use the [issue forms](https://github.com/AsiBackbone/AsiBackbone/issues/new/choose) instead. Report vulnerabilities privately through the [Security Policy](SECURITY.md).

## Open proposals, bounded authority

> **Proposal is open. Authority is bounded.**

Anyone may submit a proposal through [AsiBackbone Organization Discussions](https://github.com/orgs/AsiBackbone/discussions), including one drafted with AI assistance; the person who posts it is responsible for it. In this community process, human maintainers alone decide whether a proposal becomes organizational work and authorize any downstream action. See the [public proposal intake guidance](https://github.com/AsiBackbone/.github/blob/main/CONTRIBUTING.md#public-proposal-intake).

## Support and project stewardship

- Use the [Support Policy](SUPPORT.md) to choose between discussions, issues, and private vulnerability reporting and to review the version-support lifecycle.
- Report sensitive concerns through the repository [Security Policy](SECURITY.md).
- See [Maintainers](MAINTAINERS.md) for current operational and publishing ownership.
- See [Governance](GOVERNANCE.md) for authoritative roles, decisions, triage, and release policy.
- See [Adopters](ADOPTERS.md) for public adoption evidence and the opt-in reporting path.

## Relationship to NetCoreApplicationTemplate

NetCoreApplicationTemplate may be used as a preferred host baseline during development and validation, but AsiBackbone does not require it.

```text
NetCoreApplicationTemplate = preferred host baseline
AsiBackbone               = optional governance/module package family
Consumer application      = chooses whether to use either or both
```

A consumer should be able to use AsiBackbone in an application generated from NetCoreApplicationTemplate, in an existing ASP.NET Core application, or in a custom host that provides the required infrastructure. See [NetCoreApplicationTemplate Host Validation](https://github.com/AsiBackbone/AsiBackbone/blob/main/docs/articles/netcoreapplicationtemplate-host-validation.md).

## Alignment boundary

AsiBackbone is a governance framework, not an intelligence engine. It implements software primitives for accountable decision flow and keeps execution authority with the host application. See [Project Boundaries and Non-Claims](https://asibackbone.github.io/AsiBackbone/articles/project-boundaries.html) for the full scope statement and safe wording guidance.

> **NuGet author signing is not required.** AsiBackbone follows the organization release-signing policy, adopted in the [NuGet Package Signing Decision Record](https://asibackbone.github.io/AsiBackbone/articles/nuget-package-signing-decision.html), which records the residual risks, consumer limitations, and reconsideration triggers. The packages NuGet.org serves carry NuGet.org's repository signature, verifiable with `dotnet nuget verify --all`; they carry no AsiBackbone author signature. Beginning with `7.5.4`, each exact GitHub release build package has a Sigstore keyless signature bundle from the protected release workflow. The project also publishes durable release-attached SBOMs, package/SBOM provenance, Source Link metadata, and package hashes as distinct trust signals; none is presented as a NuGet author-signing guarantee. For verification guidance, see the [7.5.7 Consumer Verification Guide](https://asibackbone.github.io/AsiBackbone/articles/consumer-verification-757.html) and [**7.5.7 Release Notes**](https://asibackbone.github.io/AsiBackbone/articles/release-notes-757.html).

## Design principles

- Keep Core small.
- Keep Core dependency-light.
- Avoid hidden host assumptions.
- Prefer explicit integration over magic.
- Let the host own infrastructure.
