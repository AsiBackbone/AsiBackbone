# Upgrade from 7.x to 8.0

> **In preparation.** `8.0.0` is being prepared on the `release/8.0.0` branch and has not been released. This guide
> lists the breaking changes merged for 8.0 so far and grows as further approved changes land. Version 8.0 is not tagged
> before 2027-03-26, and its complete breaking-change inventory is announced in GitHub Discussions at least 30 days
> before the tag, as the [deprecation and major-release policy](api-compatibility-and-semver.md#deprecation-and-major-release-policy)
> requires.

## Endpoint governance metadata is required by default

In 7.x, `UseAsiBackboneEndpointGovernance()` passed selected endpoints with no AsiBackbone governance metadata to the
next middleware unless a host opted into `EndpointGovernanceOptions.RequireGovernanceMetadata`. In 8.0 that option
defaults to `true`. An unmarked endpoint, or a request that reaches the middleware before routing has selected an
endpoint, is blocked with the generic `403 Forbidden` path.

Inventory every route covered by the middleware. Add governance metadata to protected routes and mark deliberate
public, health, or compatibility exemptions explicitly:

```csharp
app.MapGet("/health", () => Results.Ok())
    .AllowMissingGovernanceMetadata();
```

A host that needs staged migration can temporarily restore 7.x behavior:

```csharp
builder.Services.Configure<EndpointGovernanceOptions>(options =>
{
    options.RequireGovernanceMetadata = false;
});
```

When logging is available, the global opt-out warns whenever it passes an unmarked endpoint. The three missing-provider
compatibility settings also warn when exercised, and now skip only the unavailable stage: a missing policy evaluator
cannot skip capability or audit, and a missing audit sink cannot turn a denial, deferral, escalation, or required
acknowledgment into an executable result. These warnings are not durable audit receipts.

Place the middleware after routing and authentication. Registration alone cannot prove that the middleware is present
or correctly ordered, and it cannot govern internal methods, background work, message handlers, direct calls, or any
other operation outside the framework boundary. Installing the package does not automatically protect all application
operations; the host owns execution enforcement, authentication, authorization, durable audit storage, monitoring,
and every non-HTTP governance boundary.

## Removed obsolete compatibility members

AsiBackbone `7.1.0` (2026-10-03) deprecated three public members with the compiler diagnostics `ASIB901`, `ASIB902`,
and `ASIB903`, and shipped their replacements in the same release. Version 8.0 removes them (#929). The removals are
the only public API changes in this group; every replacement already exists in `7.x`.

| Diagnostic | Removed member | Package | Replacement |
| --- | --- | --- | --- |
| `ASIB901` | `CapabilityGrantValidationOptions.CreateExecutionBoundary(...)` | `AsiBackbone.Core` | `CapabilityGrantValidationOptions.CreateBoundExecutionBoundary(CapabilityGrantBindingExpectations, ...)` |
| `ASIB902` | `GovernanceSignatureInput.CreateLegacy(string)` | `AsiBackbone.Core` | `GovernanceSignatureInput.CreateV1(CanonicalPayloadHash, IReadOnlyDictionary<string, string>?)`; for evidence signed before 6.0, `VerificationPolicyContext.WithLegacySignatureInputAllowed()` |
| `ASIB903` | `GovernanceOutboxDrainWorkerOptions.RetryClock` | `AsiBackbone.AspNetCore` | A registered `TimeProvider` |

### Who is affected

Source that still references a removed member, including code that suppressed the warning with `#pragma warning
disable ASIB90x` or `<NoWarn>`, no longer compiles against 8.0. Suppressions cannot restore a removed member. Search
for the three diagnostic IDs and the three member names, migrate each call site as shown below, and then delete the
suppressions.

Assemblies compiled against `7.x` that call a removed member fail at run time with `MissingMethodException` when that
call is reached, so rebuild every assembly that references AsiBackbone against 8.0.

Code that already builds against `7.x` with no `ASIB901`, `ASIB902`, or `ASIB903` warnings needs no source change
for this group.

### ASIB901: `CreateExecutionBoundary` is removed

`CreateExecutionBoundary(...)` always threw `InvalidOperationException` in `7.x`, so removing it changes compilation
only, not runtime behavior. Replace each call with `CreateBoundExecutionBoundary(...)` and pass
`CapabilityGrantBindingExpectations`, built from the authenticated subject, as the required first argument. Include the
requested operation when the issuer restricted the grant to an operation.

```csharp
// 7.x: compiled with ASIB901, then failed closed if executed. Does not compile in 8.0.
CapabilityGrantValidationOptions.CreateExecutionBoundary(
    issuer: "policy-engine",
    audience: "robotics-gateway",
    scopes: ["robotics.execute"]);

// 8.0: authoritative subject binding is required.
CapabilityGrantValidationOptions.CreateBoundExecutionBoundary(
    CapabilityGrantBindingExpectations.Create(
        authenticatedSubjectId,
        "robotics.execute"),
    issuer: "policy-engine",
    audience: "robotics-gateway",
    scopes: ["robotics.execute"]);
```

Code that intentionally performs only structural or temporal validation should use `CreateMetadataValidation(...)`. See
[Capability Grant Hardening](capability-grant-hardening.md).

### ASIB902: `GovernanceSignatureInput.CreateLegacy` is removed

New signing and verification code should use the version 1 input, which binds the canonical descriptors, the payload
hash, and the signing policy version and hash. In normal package use `GovernanceArtifactSigner` supplies it
automatically.

```csharp
CanonicalPayloadHash canonicalHash = CanonicalPayloadHasher.ComputeHash(payload);
ReadOnlyMemory<byte> signatureInput = GovernanceSignatureInput.CreateV1(canonicalHash, signingMetadata);
```

**Verification of evidence signed before 6.0 is preserved.** Removing the public factory does not remove legacy
verification. `GovernanceArtifactVerifier` keeps building the pre-6.0 hash-only input internally when the verification
context opts in, so no suppression and no call to a removed member is needed:

```csharp
VerificationPolicyContext historicalReview =
    VerificationPolicyContext.Default.WithLegacySignatureInputAllowed();
```

A legacy signature accepted through that path authenticates the canonical payload hash only, so it cannot satisfy
`ExpectedPolicyVersion` or `ExpectedPolicyHash`. The opt-in is supported and is not planned for removal. See
[Cryptographic Security Posture](cryptographic-security-posture.md).

The fallback of `SigningRequest`, `SignatureVerificationRequest`, and `ManagedKeySignRequest` to the hash-only input
when no `SignatureInput` is supplied is unchanged in this group; analyzer `ASIB004` continues to report it.

A test double or migration tool that must deliberately produce hash-only input can compute the same bytes directly:
`Encoding.UTF8.GetBytes(signingHash.Trim())`. Do not use those bytes for new artifacts.

### ASIB903: `GovernanceOutboxDrainWorkerOptions.RetryClock` is removed

The hosted outbox drain worker now reads the registered `TimeProvider` exclusively, so the worker, the drain, and other
`TimeProvider` consumers such as signing providers always share one clock. The options type no longer exposes a clock,
and `Validate()` no longer checks one. Remove `RetryClock` assignments and register a `TimeProvider`:

```csharp
// 7.x: compiled with ASIB903. Does not compile in 8.0.
builder.Services.AddAsiBackboneGovernanceOutboxDrainWorker(options =>
{
    options.RetryClock = () => DateTimeOffset.UtcNow;
});

// 8.0: one registered clock.
builder.Services.AddSingleton(TimeProvider.System);
builder.Services.AddAsiBackboneGovernanceOutboxDrainWorker(options =>
{
    options.BatchSize = 100;
});
```

When no `TimeProvider` is registered the worker uses `TimeProvider.System`, which matches the 7.x default. Tests that
pinned drain time through `RetryClock` should register a fake `TimeProvider`, such as `FakeTimeProvider` from
`Microsoft.Extensions.TimeProvider.Testing`. See [Hosted Governance Outbox Drain](hosted-governance-outbox-drain.md).

### What does not change in this group

- Package IDs, namespaces, and the `net10.0` target.
- Signed payload bytes, the version 1 signature-input format, canonical artifact tags, schema versions, JSON property
  names, EF Core tables and columns, reason codes, and OpenTelemetry names.
- Runtime behavior of the replacements, and of `CreateExecutionBoundary` callers, which already failed closed.
- Verification of pre-6.0 evidence through `VerificationPolicyContext.WithLegacySignatureInputAllowed()`.
- Analyzer diagnostics `ASIB001` through `ASIB004`. The `ASIB901`–`ASIB903` IDs were compiler `[Obsolete]` diagnostics,
  not analyzer rules, so no analyzer is removed.

## Compatibility evidence

- The public API baselines in `eng/api-baseline/` drop exactly the three removed members.
- `src/AsiBackbone.Core/CompatibilitySuppressions.xml` and `src/AsiBackbone.AspNetCore/CompatibilitySuppressions.xml`
  record exact `CP0002` package-validation entries for the removed members (the `RetryClock` getter and setter count as
  two). Package validation remains enabled for every other compatibility change.

## Related documentation

- [ASIB901 migration guide](asib901-create-execution-boundary.md)
- [ASIB902 migration guide](asib902-legacy-signature-input.md)
- [ASIB903 migration guide](asib903-outbox-retry-clock.md)
- [8.0.0 Release Notes (draft)](release-notes-800.md)
- [API Compatibility and SemVer](api-compatibility-and-semver.md)
