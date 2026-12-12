# AsiBackbone 7.5.8 Release Notes

Release date: 2026-12-12

`7.5.8` is a backward-compatible development-dependency,
documentation-tooling, sample-hosting, and workflow maintenance patch for the
stable `7.x` package family. It services xUnit test tooling, Aspire AppHost
tooling, DocFX and report generation, aligns the custom DocFX layout with the
pinned template, and refreshes release-runner hardening. Package and file
versions advance to `7.5.8` and `7.5.8.0`; binary assembly identity remains
`7.0.0.0`.

## Test and sample-hosting dependencies

- `xunit.runner.visualstudio` advances from 4.0.1 to 4.0.2 and `xunit.v3`
  advances from 4.0.3 to 4.0.4 for repository tests.
- The optional Aspire sample advances `Aspire.Hosting.AppHost` and
  `Aspire.Hosting.Dotnet` from 17.0.0 to 17.0.1, with platform lock files
  refreshed for the sample graph.
- These changes do not add or change dependencies declared by shipped
  `AsiBackbone.*` packages.

## Documentation and reporting tools

- DocFX advances from 2.81.0 to 2.82.0.
- The custom modern-template override is aligned with the pinned DocFX 2.82
  template. It preserves right-to-left direction and stylesheet selection,
  localized navigation labels, and added localization metadata while retaining
  AsiBackbone's canonical, social, structured-data, accessibility, and Content
  Security Policy additions.
- The landing-page validator tracks the DocFX 2.82 root element so drift in
  the maintained override continues to fail closed.
- `dotnet-reportgenerator-globaltool` advances from 5.6.1 to 5.6.2.

## Workflow servicing

- The pinned `step-security/harden-runner` action advances from 2.23.0 to
  2.24.0 in package publication and stable release validation workflows.
- Release-runner egress policy remains in audit mode. Publication permissions,
  protected-tag requirements, package validation, provenance, signing, and
  post-publication verification controls are unchanged.

## Compatibility

No stable public signature, durable schema, canonical wire value, package ID,
public namespace, target framework, documented default, shipped runtime
dependency declaration, or runtime decision behavior changes in this patch.
Managed assemblies retain `AssemblyVersion` `7.0.0.0`, and the package family
remains on `net10.0`.

## Upgrade actions

1. Update adopted `AsiBackbone.*` packages to `7.5.8` together.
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

Stable publication occurs only from the protected `v7.5.8` tag after the
release-preparation pull request is merged to `main` and required hosted checks
pass on the release candidate. The date above is the planned release date;
publication and hosted evidence must be verified separately.

See also:

- [7.5.8 Release Readiness Record](release-readiness-758.md)
- [7.5.8 Consumer Verification Guide](consumer-verification-758.md)
- [7.5.7 Release Notes](release-notes-757.md)
- [Supply Chain and Provenance](supply-chain-provenance.md)
- [API Compatibility and SemVer](api-compatibility-and-semver.md)
