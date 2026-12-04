# AsiBackbone.Analyzers

[![NuGet](https://img.shields.io/nuget/v/AsiBackbone.Analyzers?label=NuGet)](https://www.nuget.org/packages/AsiBackbone.Analyzers)
[![NuGet Downloads](https://img.shields.io/nuget/dt/AsiBackbone.Analyzers?label=downloads)](https://www.nuget.org/packages/AsiBackbone.Analyzers)

Roslyn analyzer safety rails for AsiBackbone governance flows.

> **New to AsiBackbone?** Start with the concept, not this package: [Intent to Execution: An Accountability Pattern](https://asibackbone.github.io/AsiBackbone/articles/intent-to-execution-pattern.html) and the [documentation site](https://asibackbone.github.io/AsiBackbone/). This README covers one package in the family.

> **Important:**
> This package does not add runtime enforcement, persistence, transactions, audit storage, outbox delivery, legal protection, or compliance certification.

## Rule inventory and severity

| Rule | Default severity | Production posture | Summary |
| --- | --- | --- | --- |
| `ASIB001` | Warning | Advisory safety rail | Governance artifact created or returned and then discarded. |
| `ASIB002` | Warning | Recommended production CI error | Local-development signing is registered or instantiated inside a production environment branch. |
| `ASIB003` | Warning | Recommended production CI error | Local-development signing is registered with no environment guard. |
| `ASIB004` | Warning | Advisory safety rail | Signing or verification request created without an explicit `SignatureInput`. |

Analyzer warnings are advisory by default. Hosts can keep exploratory rules as warnings while elevating high-risk production misconfiguration rules, such as `ASIB002`, to errors in production CI with `.editorconfig`.

## ASIB001 - Persist or continue AsiBackbone governance artifact

`ASIB001` warns when an AsiBackbone governance artifact is created or returned and then discarded.

Examples include discarded governance decisions, decision receipt, outbox entries, capability grants, acknowledgment responses, and governance emission results.

```csharp
GovernanceDecision.Allow(); // ASIB001
_ = GovernanceDecision.Allow(); // ASIB001
```

Persist the artifact, pass it to a durable audit/outbox path, return it to the caller, or route it into a host-owned continuation before execution.

```csharp
GovernanceDecision decision = GovernanceDecision.Allow();
return decision;
```

Calls through the built-in audit, outbox, and capability-use persistence interfaces are recognized as persistence boundaries, so their artifact-returning write operations can be awaited without triggering `ASIB001`:

```csharp
await auditLedgerStore.AppendAsync(record, cancellationToken); // No ASIB001
await governanceOutboxStore.SaveAsync(entry, cancellationToken); // No ASIB001
```

Assigning an unawaited `Task<T>` or `ValueTask<T>` that produces a governance artifact still triggers `ASIB001`. Await the operation before storing or continuing the artifact.

## ASIB002 - Do not wire local-development signing in production branches

`ASIB002` warns when a local-development signing type is registered, instantiated, or passed into a service-registration call inside an explicit production branch.

```csharp
if (builder.Environment.IsProduction())
{
    builder.Services.AddSingleton<LocalDevelopmentSigningService>(); // ASIB002
}
```

```csharp
if (environment.EnvironmentName == "Production")
{
    builder.Services.AddSingleton(LocalDevelopmentSigningOptions.Create()); // ASIB002
}
```

The rule intentionally requires a recognizable production signal, such as `IHostEnvironment.IsProduction()` or an `EnvironmentName == "Production"` comparison. It does not warn merely because a non-test project references the package; that avoids noisy diagnostics for samples, local-only hosts, and explicit development wiring.

Use a host-owned production signing provider, managed-key adapter, or verification boundary instead of the local-development provider on production paths. Consider elevating this rule to an error in production CI:

```ini
dotnet_diagnostic.ASIB002.severity = error
```

## ASIB003 - Guard local-development signing by environment

`ASIB003` warns when a local-development signing type is registered with no environment guard at all. `ASIB002` only sees calls inside an explicit production branch, so an unconditional registration, the shape that actually reaches production, needs its own rule. Put the registration behind an environment check.

`LocalDevelopmentSigningOptions.AllowInProduction` is a runtime opt-in; the analyzer does not inspect that option and setting it does not suppress `ASIB003`. If deliberately unconditional wiring has been separately reviewed, pair the runtime opt-in with `AsiBackboneProductionConfigurationReviewedAttribute` on the containing method or type, or narrowly suppress `ASIB003`.

```csharp
builder.Services.AddSingleton<LocalDevelopmentSigningService>(); // ASIB003
```

## ASIB004 - Set SignatureInput on signing and verification requests

`ASIB004` warns when a `SigningRequest`, `SignatureVerificationRequest`, or `ManagedKeySignRequest` is created without an effective `SignatureInput`. Omitted input and statically empty values such as `default`, `ReadOnlyMemory<byte>.Empty`, or `new ReadOnlyMemory<byte>()` fall back to the pre-6.0 hash-only input, which does not authenticate the canonical descriptors or the signing policy version and hash. A signature produced that way fails default version 1 verification. The fallback happens inside the request type and produces no compiler diagnostic of its own, which is why `ASIB004` reports it.

```csharp
var request = new SigningRequest(canonicalHash.HashValue, canonicalHash.HashAlgorithm); // ASIB004
```

Prefer `GovernanceArtifactSigner.CreateSigningRequest(...)` and `GovernanceArtifactVerifier`, which set the input automatically. When you construct a request yourself, set the version 1 input:

```csharp
var request = new SigningRequest(canonicalHash.HashValue, canonicalHash.HashAlgorithm)
{
    SignatureInput = GovernanceSignatureInput.CreateV1(canonicalHash, signingMetadata)
};
```

## Suppression

Prefer fixing the flow. When a host application owns a custom persistence, outbox, or production-review abstraction the analyzer cannot see, use one of the normal Roslyn suppression mechanisms:

- `#pragma warning disable ASIB001`
- `#pragma warning disable ASIB002`
- `#pragma warning disable ASIB003`
- `#pragma warning disable ASIB004`
- `.editorconfig` severity configuration
- `SuppressMessageAttribute`

`ASIB001` also honors a host-defined marker attribute named `AsiBackbonePersistenceHandledAttribute` on the containing method or type. The package does not ship that marker as a runtime contract; hosts that want this pattern may define it in their own application or shared infrastructure project.

```csharp
[AttributeUsage(AttributeTargets.Method | AttributeTargets.Class)]
internal sealed class AsiBackbonePersistenceHandledAttribute : Attribute;
```

`ASIB002` honors a host-defined marker attribute named `AsiBackboneProductionConfigurationReviewedAttribute` on the containing method or type for rare cases where the host intentionally demonstrates or rejects a production-local-development path and has reviewed the risk.

```csharp
[AttributeUsage(AttributeTargets.Method | AttributeTargets.Class)]
internal sealed class AsiBackboneProductionConfigurationReviewedAttribute : Attribute;
```

## Non-goals

- Compile-time proof of transactional correctness.
- Replacement for durable audit storage, outbox persistence, transaction tests, or integration tests.
- Runtime enforcement or execution gating.
- Production key custody, tamper-evidence, legal non-repudiation, compliance certification, or managed-key security.
- EF Core, ASP.NET Core, cloud, robotics, or provider-specific dependencies.
