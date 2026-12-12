# AsiBackbone 8.0.0 Release Notes (Draft)

Release date: not released. `8.0.0` is in preparation on the `release/8.0.0` branch and is not tagged before
2027-03-26.

> These notes record the changes merged for 8.0 so far. They are completed, together with version metadata, the
> breaking-change announcement, and consumer verification, before the release is tagged.

## Summary

`8.0.0` is a major release for the AsiBackbone package family. It removes the public compatibility members that
`7.1.0` deprecated. Package IDs and the `net10.0` target remain unchanged.

Consumers moving from `7.x` must follow [Upgrade from 7.x to 8.0](upgrade-700-to-800.md).

## Breaking changes

### Endpoint governance metadata is required by default (#965)

`EndpointGovernanceOptions.RequireGovernanceMetadata` now defaults to `true`. When endpoint-governance middleware is
enabled, selected endpoints without governance metadata are blocked unless marked with
`AllowMissingGovernanceMetadata()`. Hosts can temporarily restore 7.x pass-through behavior by setting the option to
`false`; exercised permissive metadata and missing-provider paths emit structured warnings when logging is available.

Missing-policy-evaluator compatibility mode continues through capability and audit stages. Missing-audit-sink
compatibility mode preserves the current decision and final outcome mapping instead of returning an allowed result.
Middleware presence, ordering, durable audit, and operations outside the HTTP pipeline remain host responsibilities.

### Removed obsolete compatibility members (#929)

The three members deprecated in `7.1.0` (2026-10-03) are removed. Each replacement shipped in `7.1.0` and is unchanged.

| Diagnostic | Removed member | Replacement |
| --- | --- | --- |
| `ASIB901` | `CapabilityGrantValidationOptions.CreateExecutionBoundary(...)` (`AsiBackbone.Core`) | `CreateBoundExecutionBoundary(CapabilityGrantBindingExpectations, ...)` |
| `ASIB902` | `GovernanceSignatureInput.CreateLegacy(string)` (`AsiBackbone.Core`) | `GovernanceSignatureInput.CreateV1(...)` |
| `ASIB903` | `GovernanceOutboxDrainWorkerOptions.RetryClock` (`AsiBackbone.AspNetCore`) | A registered `TimeProvider` |

- `CreateExecutionBoundary(...)` already failed closed in `7.x`, so its removal changes compilation only.
- Verification of evidence signed before 6.0 remains supported through
  `VerificationPolicyContext.WithLegacySignatureInputAllowed()`; `GovernanceArtifactVerifier` builds the hash-only
  input internally.
- The hosted outbox drain worker reads the registered `TimeProvider` exclusively, and
  `GovernanceOutboxDrainWorkerOptions.Validate()` no longer checks a clock delegate.

Source that references a removed member no longer compiles, and `7.x`-compiled assemblies that call one fail with
`MissingMethodException`. Rebuild against 8.0 after migrating.

## Compatibility evidence

- Public API baselines drop exactly the three removed members.
- Exact `CP0002` package-validation suppressions in the Core and ASP.NET Core packages classify the removals as
  intentional 8.0 breaks; package validation stays enabled for all other changes.

## Related documentation

- [Upgrade from 7.x to 8.0](upgrade-700-to-800.md)
- [8.0.0 Release Readiness Record (draft)](release-readiness-800.md)
- [ASIB901](asib901-create-execution-boundary.md), [ASIB902](asib902-legacy-signature-input.md), and
  [ASIB903](asib903-outbox-retry-clock.md) migration guides
