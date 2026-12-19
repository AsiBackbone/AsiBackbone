# AsiBackbone 7.5.9 Release Readiness Record

Release date: 2026-12-19

`7.5.9` is a backward-compatible security-validation, dependency,
test-tooling, and workflow maintenance patch for the stable `7.x` package
family. Public APIs, durable schemas, canonical wire values, target framework,
documented defaults, runtime behavior, and binary assembly identity remain
unchanged. Shipped EF Core and logging dependency declarations advance by
patch within the supported .NET 10 line.

This record is a pre-tag checklist. Do not create `v7.5.9` or publish packages
until the release-preparation pull request is merged to protected `main` and
the required hosted checks pass on the release candidate. Check each item only
when its evidence exists.

## Version and compatibility boundary

- [x] `Directory.Build.props` resolves package version `7.5.9`.
- [x] `AssemblyVersion` remains `7.0.0.0` and `FileVersion` is `7.5.9.0`.
- [x] `CITATION.cff` and `.zenodo.json` report version `7.5.9`, release date
  `2026-12-19`, and canonical product title `AsiBackbone`.
- [x] Template fallback package references and the five-minute evaluator use
  `7.5.9`.
- [x] Tracked NuGet lock files are refreshed for the `7.5.9` in-repository
  graph.
- [x] Documentation publication state identifies `7.5.9` as released and
  current for the stable tag candidate.
- [x] The committed API baseline records `7.5.9` with no stable API change.

## Compatibility and release-security review

- [x] No public signature, durable schema, canonical wire value, package ID,
  namespace, target framework, documented default, runtime decision behavior,
  or binary assembly identity change exists relative to `v7.5.8`.
- [x] Shipped EF Core and logging dependencies remain on supported .NET 10
  patch versions; compiler-facing Roslyn dependencies remain aligned with the
  compiler in the supported .NET 10 SDK.
- [x] MessagePack remains isolated to the optional Aspire sample. Test SDK,
  ReportGenerator, and Stryker remain repository-development tooling.
- [x] DAST disposition matching remains fail closed and summary output omits
  query values, credentials, payloads, cookies, and response evidence.
- [x] CodeQL pins include the upstream 4.39.7 security fix without broadening
  workflow permissions or analysis scope.

## Local release-candidate validation

- [x] Version and tag consistency pass for `7.5.9` and `v7.5.9`.
- [x] Documentation release-claim and current-terminology validation pass.
- [x] Public API baseline and documentation-continuity validation pass.
- [x] Package lock-file, XML-documentation, landing-page, agent-governance, and
  generated-HTML validators pass.
- [x] Locked Release restore passes.
- [x] Release build passes with zero warnings and errors.
- [x] The full local test suite passes with zero failures.
- [x] Formatting verification passes.
- [x] Strict DocFX generation passes.
- [x] All eleven stable packages pack as `7.5.9` and pass package metadata and
  content validation.
- [x] Package SBOM and manifest generation pass.
- [x] Template, five-minute evaluator, stable-package integration, and clean
  external-consumer smoke tests pass.

### Recorded local evidence

- Locked Release restore completed for the solution. Debug and Release solution
  builds completed with zero warnings and zero errors.
- The full Release test run completed with 2,255 passing tests, 14 expected
  provider-environment skips, and zero failures across 10 test assemblies.
- Formatting verification completed without changes. DAST alert-gate and plan
  self-tests and live validation passed, including disposition-only validation.
- Strict DocFX built 563 HTML files with zero warnings and zero errors. Version
  and tag, release-claim, current-terminology, public API, local documentation
  continuity, XML-documentation, landing-page, generated-HTML metadata,
  agent-governance, release-evidence, repository-signature, and Sigstore
  verification tests passed. The two new current release URLs remain pending
  public site deployment.
- All 10 stable public API baselines matched the generated documentation.
- All 11 stable packages packed as `7.5.9`, passed version and NuGet metadata
  validation, and produced SPDX SBOMs plus the aggregate manifest.
- The package-consuming template lock was regenerated against the exact local
  `7.5.9` package graph. Both supported generated host styles restored in
  locked mode and built with zero warnings and zero errors.
- The external-consumer smoke test passed, including the expected `ASIB001`
  analyzer failure, corrected clean build, five-minute evaluator, and governed
  execution probe. All six stable-package integration scenarios passed.
- The vendored NCAT contract vectors matched their immutable reviewed commit
  and current NCAT `main`.

Hosted-only checks and publication evidence remain unchecked.

## Hosted evidence required before tagging

- [ ] CI, stable release validation, CodeQL, dependency review, dependency
  scanning, provider-contention, DAST, template smoke, external-consumer,
  agent-governance, and documentation link validation jobs are green for the
  release-candidate commit.
- [ ] The non-publishing package workflow produces the expected packages,
  SBOMs, hash manifest, and package and SBOM provenance attestations for
  maintainer review.
- [ ] The protected `v7.5.9` tag workflow passes the locked template restore
  and build against the exact tag-built packages before attestation or
  publication.
- [ ] The tag will be created from the validated commit already merged to
  protected `main`, after CI on that merge commit has completed.

## Post-publish evidence

- [ ] All eleven packages are visible on NuGet.org at `7.5.9` with expected
  metadata, README content, icons, repository commit data, and repository
  signatures.
- [ ] The post-publication quality workflow verifies the primary NuGet.org
  repository signature for every downloaded package.
- [ ] The GitHub Release contains packages, symbols, SBOMs, manifests, hashes,
  release notes, provenance evidence, and one Sigstore bundle per `.nupkg`.
- [ ] Source Link, GitHub attestation, Sigstore identity, digest, and negative
  verification checks pass against the exact published artifacts.
- [ ] The documentation site publishes the `7.5.9` release pages and sitemap.

See also:

- [7.5.9 Release Notes](release-notes-759.md)
- [7.5.9 Consumer Verification Guide](consumer-verification-759.md)
- [Stable Release Validation](release-validation.md)
- [Supply Chain and Provenance](supply-chain-provenance.md)
- [API Compatibility and SemVer](api-compatibility-and-semver.md)
