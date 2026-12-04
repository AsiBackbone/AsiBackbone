# ASIB902: Legacy Signature Input Compatibility

> Historical 7.x diagnostic guide. The public `GovernanceSignatureInput.CreateLegacy(string)` factory and its `ASIB902` diagnostic metadata are removed in 8.0 (#929). Verification of evidence signed before 6.0 through `VerificationPolicyContext.WithLegacySignatureInputAllowed()` remains supported. See the [7.x to 8.0 upgrade guide](upgrade-700-to-800.md#asib902-governancesignatureinputcreatelegacy-is-removed).

`ASIB902` is reported when source code calls `GovernanceSignatureInput.CreateLegacy(string)`, the public factory for the pre-6.0 hash-only signature input.

The method remains callable in the `7.x` line. `ASIB902` is emitted as a compiler warning, but projects that enable `TreatWarningsAsErrors` (or otherwise promote warnings to errors) will fail to build until the affected call sites are migrated or the diagnostic is narrowly suppressed. AsiBackbone itself enables `TreatWarningsAsErrors`, so consumers using the same policy should treat this warning as an upgrade-blocking migration item.

Verifying historical artifacts is **not** deprecated. `VerificationPolicyContext.WithLegacySignatureInputAllowed()` remains a supported opt-in with no planned removal, because governance evidence signed before 6.0 must stay verifiable for its audit-retention period.

## Why `CreateLegacy` is deprecated

Since 6.0, AsiBackbone signs a versioned signature input created by `GovernanceSignatureInput.CreateV1(...)`. The version 1 input binds the canonical artifact descriptors, payload hash, and signing policy version/hash into the bytes that are signed. The legacy input authenticates only the payload hash.

Producing hash-only input for new artifacts would therefore preserve a weaker trust boundary: policy metadata can be carried beside the signature without being authenticated by it. Code that verifies historical artifacts does not need `CreateLegacy`; `GovernanceArtifactVerifier` builds the legacy input itself when the verification context opts in.

## Migrate new signing code

Do not create hash-only signature input for new artifacts.

```csharp
CanonicalPayloadHash canonicalHash = CanonicalPayloadHasher.ComputeHash(payload);
ReadOnlyMemory<byte> signatureInput = GovernanceSignatureInput.CreateV1(
    canonicalHash,
    signingMetadata);
```

In normal package use, prefer `GovernanceArtifactSigner`; it supplies the version 1 `SigningRequest.SignatureInput` automatically. When you construct a `SigningRequest` or `SignatureVerificationRequest` yourself, set `SignatureInput`. A request without it falls back to the hash-only input.

## Verify historical artifacts

Current artifacts should use the ordinary verification context without enabling the legacy retry path:

```csharp
VerificationPolicyContext context = VerificationPolicyContext.Default;
```

or create the required key/provider/policy pins with `VerificationPolicyContext.Create(...)` and leave legacy fallback disabled.

To review or migrate artifacts signed before 6.0, opt in explicitly on the context you pass to `GovernanceArtifactVerifier`. No suppression is needed:

```csharp
VerificationPolicyContext historicalReview =
    VerificationPolicyContext.Default.WithLegacySignatureInputAllowed();
```

A legacy signature accepted through that path authenticates the canonical payload hash only. It cannot satisfy `ExpectedPolicyVersion` or `ExpectedPolicyHash`, because those labels were not part of the pre-6.0 signature input. Use the opt-in for historical review paths, not for new execution decisions.

## Removal in 8.0

`CreateLegacy` is removed in `8.0`, after the deprecation window required by the repository's [deprecation and major-release policy](api-compatibility-and-semver.md#deprecation-and-major-release-policy). Removing the public factory does not remove legacy verification: `GovernanceArtifactVerifier` keeps building the hash-only input internally for contexts that opt in.

Remove any `ASIB902` suppressions once their call sites are migrated; they have no effect in 8.0. A test double or migration tool that must deliberately reproduce the pre-6.0 bytes can compute `Encoding.UTF8.GetBytes(signingHash.Trim())`; never use them for new artifacts.
