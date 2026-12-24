# AsiBackbone 7.5.9 Release Notes

Release date: 2026-12-19

`7.5.9` is a backward-compatible security-validation, dependency,
test-tooling, and workflow maintenance patch for the stable `7.x` package
family. It improves ZAP DAST result interpretation and fail-closed disposition
matching, services shipped EF Core and logging dependencies within .NET 10,
and updates optional sample and repository tooling. Package and file versions
advance to `7.5.9` and `7.5.9.0`; binary assembly identity remains `7.0.0.0`.

## DAST validation and reporting

- ZAP DAST summaries now report instance-based High, Medium, Low, and
  Informational totals while retaining per-rule detail.
- The displayed verdict and process exit status derive from the same evaluated
  result. Scope and passive-scanner checks are reported separately.
- Reviewed dispositions may require exact scanner confidence or an explicitly
  empty evidence field. Missing or changed scanner fields leave the instance
  unsuppressed.
- Summary output explains applied, unused, and expired dispositions without
  exposing query values, credentials, payloads, cookies, or response evidence.

## Dependency and tooling maintenance

- Shipped Entity Framework Core packages advance from 10.0.15 to 10.0.16, and
  `Microsoft.Extensions.Logging.Abstractions` advances from 10.0.15 to
  10.0.16. These remain patch updates in the supported .NET 10 line.
- `Microsoft.NET.Test.Sdk` advances from 18.12.0 to 18.13.0 for repository
  tests. ReportGenerator advances from 5.6.2 to 5.6.3, and Stryker advances
  from 5.1.0 to 5.2.0.
- MessagePack advances from 3.1.12 to 4.1.1 in the optional Aspire sample.
  Shipped `AsiBackbone.*` packages do not declare MessagePack.
- CodeQL Action pins advance through 4.39.7 in CI, Scorecard, and dependency
  scanning. The final pin includes the upstream token-exposure advisory fix;
  workflow permissions and analysis scope are unchanged.

## Compatibility

No stable public signature, durable schema, canonical wire value, package ID,
public namespace, target framework, documented default, runtime decision
behavior, or binary assembly identity changes in this patch. Managed
assemblies retain `AssemblyVersion` `7.0.0.0`, and the package family remains
on `net10.0`. Consumers should inspect the shipped EF Core and logging patch
updates in their resolved graph.

## Upgrade actions

1. Update adopted `AsiBackbone.*` packages to `7.5.9` together.
2. Restore and inspect the resolved dependency graph, rebuild with warnings
   enabled, and run the consumer's integration tests.
3. When admitting GitHub release build packages, verify their Sigstore bundles
   against the exact release tag, source commit, and protected workflow
   identity described in the consumer verification guide.
4. When admitting packages from NuGet.org, verify their repository signatures
   independently with `dotnet nuget verify --all`.

Consumers moving from `6.x` must still complete the
[6.x to 7.0 upgrade guide](upgrade-600-to-700.md).

## Release verification

Stable publication occurs only from the protected `v7.5.9` tag after the
release-preparation pull request is merged to `main` and required hosted checks
pass on the release candidate. The date above is the planned release date;
publication and hosted evidence must be verified separately.

See also:

- [7.5.9 Release Readiness Record](release-readiness-759.md)
- [7.5.9 Consumer Verification Guide](consumer-verification-759.md)
- [7.5.8 Release Notes](release-notes-758.md)
- [Supply Chain and Provenance](supply-chain-provenance.md)
- [API Compatibility and SemVer](api-compatibility-and-semver.md)
