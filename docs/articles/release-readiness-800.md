# AsiBackbone 8.0.0 Release Readiness Record (Draft)

Release candidate date: not set. `8.0.0` is in preparation on the `release/8.0.0` branch.

## Release intent

`8.0.0` is a major release for the AsiBackbone package family. This record collects the evidence for each approved
8.0 change as it lands. It is a pre-tag checklist: do not create `v8.0.0` or publish packages until every required
gate and validation below is complete on the final release-candidate commit.

## Policy gates

These gates come from the [deprecation and major-release policy](api-compatibility-and-semver.md#deprecation-and-major-release-policy)
and are tracked in issue #929.

- [ ] At least 90 days have elapsed since `7.1.0` (2026-10-03), the first release to publish `ASIB901`–`ASIB903`
  (window completes 2027-01-01).
- [x] At least one subsequent `7.x` minor release has been published (`7.2.0` through `7.5.0`).
- [ ] The removals ship only at the 8.0 major boundary.
- [ ] Major-release spacing is satisfied; 8.0 is not tagged before 2027-03-26.
- [ ] The planned major release and complete breaking-change inventory are announced in GitHub Discussions at least 30
  days before the tag.
- [ ] Version metadata advances: package version `8.0.0`, `AssemblyVersion` and `FileVersion` `8.0.0.0`.

## Compatibility boundary

- Package IDs and the `net10.0` target remain unchanged.
- Removed (#929): `CapabilityGrantValidationOptions.CreateExecutionBoundary(...)` (`ASIB901`),
  `GovernanceSignatureInput.CreateLegacy(string)` (`ASIB902`), and `GovernanceOutboxDrainWorkerOptions.RetryClock`
  (`ASIB903`).
- Preserved: verification of pre-6.0 evidence through `VerificationPolicyContext.WithLegacySignatureInputAllowed()`
  and the verifier's internal hash-only input path.
- Unchanged: signed payload bytes, the version 1 signature-input format, canonical tags, schema versions, JSON
  property names, EF Core tables and columns, reason codes, and OpenTelemetry names.

## Evidence for #929: removal of ASIB901–ASIB903

| Check | Result |
| --- | --- |
| Public API baselines (`eng/api-baseline/`) | `AsiBackbone.Core.txt` drops `CreateExecutionBoundary` and `CreateLegacy`; `AsiBackbone.AspNetCore.txt` drops `RetryClock`. No other baseline row changes. |
| Package validation against `7.5.3` | Exactly four `CP0002` diagnostics before suppression: `CreateExecutionBoundary`, `CreateLegacy`, and the `RetryClock` getter and setter. Each is recorded as an exact entry in `src/AsiBackbone.Core/CompatibilitySuppressions.xml` or `src/AsiBackbone.AspNetCore/CompatibilitySuppressions.xml`. All 11 `src` packages pack with package validation enabled. |
| Source and test suppressions | No `ASIB901`, `ASIB902`, or `ASIB903` suppression remains in `src`, `tests`, `samples`, or `benchmarks`. Obsolete-attribute tests are replaced by tests that the members stay removed; replacement, legacy-verification, and `TimeProvider` drain-clock coverage is retained. |
| Release build and tests | `dotnet build` (Release) succeeds with warnings as errors; `dotnet test` passes (skipped tests require external database connection strings). |
| Documentation | Changelog, these draft release notes, [Upgrade from 7.x to 8.0](upgrade-700-to-800.md), and the `ASIB901`–`ASIB903` guides list all three removals. |

## Evidence for #965: host governance integration hardening

- [x] Endpoint-governance middleware requires metadata by default; intentional endpoint exemptions and the global
  compatibility opt-out are covered by tests.
- [x] Missing policy, capability, and audit providers fail closed by default; compatibility overrides preserve later
  stages and non-executable decisions.
- [x] Exercised permissive settings emit structured warnings when logging is available, and trusted inbound correlation
  values are never included in those warnings.
- [x] Core empty-policy defaults, explicit opt-out warnings, empty builder composition, and partial registrations retain
  regression coverage.
- [x] Migration and enforcement-boundary documentation distinguish Core decisions, HTTP middleware coverage, durable
  host audit, and operations outside the framework.

## Remaining validation before tag

- [ ] Repository build, tests, formatting, public API validation, package validation, and package metadata validation
  on the final release-candidate commit.
- [ ] External-consumer and stable-package integration smoke tests on the final release-candidate commit.
- [ ] DocFX strict build and documentation validators on the final release-candidate commit.
- [ ] Consumer verification guide for `8.0.0`.

## Related documentation

- [8.0.0 Release Notes (draft)](release-notes-800.md)
- [Upgrade from 7.x to 8.0](upgrade-700-to-800.md)
