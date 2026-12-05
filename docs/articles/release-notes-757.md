# AsiBackbone 7.5.7 Release Notes

Release date: 2026-12-05

`7.5.7` is a backward-compatible security-validation, release-policy,
documentation, and dependency maintenance patch for the stable `7.x` package
family. It adds bounded enforcing dynamic application security testing, adopts
the organization release-signing policy, strengthens package and documentation
validation, and services pinned workflow dependencies. Package and file
versions advance to `7.5.7` and `7.5.7.0`; binary assembly identity remains
`7.0.0.0`.

## Dynamic application security testing

- CI now runs OWASP ZAP against the runnable plain ASP.NET Core sample and a
  disposable host generated from the workflow-produced template package.
- Both targets are loopback-only. Their plans use bounded spiders, passive
  analysis, a passive-scan canary, and five-minute active scans restricted to a
  reviewed rule allowlist. The plain sample's stateful decision route is never
  attacked.
- The alert gate fails on scope violations, a missing canary, or unsuppressed
  Medium or High alerts. Dispositions are narrow, reviewed, and time-bounded.
- Plan validation rejects unreviewed options, duplicate YAML or JSON keys,
  weakened failure handling, expanded scope, missing resource limits, and
  relaxed active-scan bounds.
- Scanner containers, target processes, and temporary state are removed on
  success, failure, timeout, and cancellation, with cleanup verified before the
  job can pass.

## Release trust and package verification

- The NuGet Package Signing Decision Record now adopts the organization
  release artifact signing and supply-chain trust policy. Native NuGet author
  signing is not required; the previous deferral is retained as superseded
  history.
- The policy distinguishes NuGet.org repository signatures, Sigstore bundles,
  GitHub build provenance, Source Link metadata, package hashes, and runtime
  governance-record signing. None is presented as an author-signing guarantee.
- Post-publication quality validation now runs `dotnet nuget verify --all` on
  every package downloaded from NuGet.org and requires the expected verified
  NuGet.org repository signature. Offline negative self-tests cover unsigned,
  author-signed, wrong-index, wrong-signer, and failed verification cases.
- Release evidence records the adopted posture and the required
  post-publication repository-signature check without claiming results that do
  not yet exist.

## Documentation and sample hardening

- The DocFX layout now carries the organization Content Security Policy
  immediately after `<meta charset>`. Validation checks the exact policy on
  rendered pages and requires every executable inline script to be covered by
  the policy hash.
- Landing-page validation now follows HTML parsing behavior more closely for
  comments, raw-text elements, script types, URL attributes, control
  characters, origins, templates, SVG, and MathML. It rejects inline event
  handlers, `javascript:` URLs in URL-bearing attributes, and unsafe or
  misplaced scripts without treating inert data blocks as executable code.
- The plain ASP.NET Core sample sends `X-Content-Type-Options: nosniff` and
  stores SQLite `DateTimeOffset` values with a sortable binary conversion,
  correcting defects found by the DAST baseline.
- The ASP.NET Core mutation report configuration again targets the current
  Acknowledgments test paths after their namespace rename.

## Dependency and workflow servicing

- Pinned GitHub Actions used by CI, package publication, Scorecard, dependency
  scanning, and workflow security receive maintenance updates.
- Microsoft.CodeAnalysis.Analyzers and Microsoft.CodeAnalysis.CSharp remain on
  5.9.0 so the packed analyzer continues to load under the compiler supplied by
  the supported .NET 10 SDK.
- Shipped `AsiBackbone.*` runtime dependency declarations do not change.

## Compatibility

No stable public signature, durable schema, canonical wire value, package ID,
public namespace, target framework, documented default, shipped runtime
dependency declaration, or runtime decision behavior changes in this patch.
Managed assemblies retain `AssemblyVersion` `7.0.0.0`, and the package family
remains on `net10.0`.

## Upgrade actions

1. Update adopted `AsiBackbone.*` packages to `7.5.7` together.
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

Stable publication occurs only from the protected `v7.5.7` tag after the
release-preparation pull request is merged to `main` and required hosted checks
pass on the release candidate. The date above is the planned release date;
publication and hosted evidence must be verified separately.

See also:

- [7.5.7 Release Readiness Record](release-readiness-757.md)
- [7.5.7 Consumer Verification Guide](consumer-verification-757.md)
- [7.5.6 Release Notes](release-notes-756.md)
- [Supply Chain and Provenance](supply-chain-provenance.md)
- [API Compatibility and SemVer](api-compatibility-and-semver.md)
