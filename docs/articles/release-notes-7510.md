# AsiBackbone 7.5.10 Release Notes

Release date: 2026-12-25

This maintenance patch updates Microsoft.Extensions.Options and Microsoft.Extensions.DependencyInjection to 10.0.16 and refreshes Aspire sample dependencies and CI workflows.

- Microsoft.Extensions.Options and Microsoft.Extensions.DependencyInjection
  advance from 10.0.15 to 10.0.16. Review direct pins in consuming projects.
- The optional Aspire sample uses YamlDotNet 18.1.2 for GHSA-r5w3-c3gf-w53h
  and Aspire.Hosting.AppHost and Aspire.Hosting.Dotnet 17.0.2.
- Entity Framework Core tests use System.Security.Cryptography.Pkcs 10.0.16.
  CI action pins were refreshed and Dependabot skips Roslyn feature updates.
- Public APIs, durable schemas, runtime decision behavior and the net10.0
  target remain unchanged. File version advances to 7.5.10.0 while assembly
  identity remains 7.0.0.0.

## Upgrade actions

1. Update adopted `AsiBackbone.*` packages to `7.5.10` together.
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

Stable publication occurs only from the protected `v7.5.10` tag after the
release-preparation pull request is merged to `main` and required hosted checks
pass on the release candidate. The date above is the planned release date;
publication and hosted evidence must be verified separately.

See also:

- [7.5.10 Release Readiness Record](release-readiness-7510.md)
- [7.5.10 Consumer Verification Guide](consumer-verification-7510.md)
- [7.5.9 Release Notes](release-notes-759.md)
- [Supply Chain and Provenance](supply-chain-provenance.md)
- [API Compatibility and SemVer](api-compatibility-and-semver.md)
