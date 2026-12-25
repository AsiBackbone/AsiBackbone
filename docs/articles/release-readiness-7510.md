# AsiBackbone 7.5.10 Release Readiness Record

Release date: 2026-12-25

This maintenance patch updates Microsoft.Extensions.Options and Microsoft.Extensions.DependencyInjection to 10.0.16 and refreshes Aspire sample dependencies and CI workflows.

This record is a pre-tag checklist. Do not create `v7.5.10` or publish packages
until the release-preparation pull request is merged to protected `main` and
the required hosted checks pass on the release candidate. Check each item only
when its evidence exists.

## Version and compatibility boundary

- [x] `Directory.Build.props` resolves package version `7.5.10`.
- [x] `AssemblyVersion` remains `7.0.0.0` and `FileVersion` is `7.5.10.0`.
- [x] `CITATION.cff` and `.zenodo.json` report version `7.5.10`, release date
  `2026-12-25`, and canonical product title `AsiBackbone`.
- [x] Template fallback package references and the five-minute evaluator use
  `7.5.10`.
- [x] Tracked NuGet lock files are refreshed for the `7.5.10` in-repository
  graph.
- [x] Documentation publication state identifies `7.5.10` as released and
  current for the stable tag candidate.
- [x] The committed API baseline records `7.5.10` with no stable API change.

## Compatibility and release-security review

- [x] No public signature, durable schema, canonical wire value, package ID,
  namespace, target framework, documented default, runtime decision behavior,
  or binary assembly identity change exists relative to `v7.5.9`.
- Microsoft.Extensions.Options and Microsoft.Extensions.DependencyInjection
  advance from 10.0.15 to 10.0.16. Review direct pins in consuming projects.
- The optional Aspire sample uses YamlDotNet 18.1.2 for GHSA-r5w3-c3gf-w53h
  and Aspire.Hosting.AppHost and Aspire.Hosting.Dotnet 17.0.2.
- Entity Framework Core tests use System.Security.Cryptography.Pkcs 10.0.16.
  CI action pins were refreshed and Dependabot skips Roslyn feature updates.
- Public APIs, durable schemas, runtime decision behavior and the net10.0
  target remain unchanged. File version advances to 7.5.10.0 while assembly
  identity remains 7.0.0.0.

## Local release-candidate validation

- Locked Release restore and build passed with zero warnings and errors.
- The solution test run passed 2,255 tests with 14 skips and zero failures.
- Version, tag and documentation release claims passed validation.
- All eleven packages passed metadata validation and generated SPDX SBOMs.
- The template restored and built against local packages. Building the raw
  template source emitted CS1591 XML documentation warnings.
- Both generated host styles built without warnings. The external consumer
  smoke test and all six stable package integration tests passed.
- Strict DocFX generation and all ten managed API comparisons passed.
  Documentation links passed with the new release notes and verification
  guide pending site deployment.

## Hosted evidence required before tagging

- [ ] CI, stable release validation, CodeQL, dependency review, dependency
  scanning, provider-contention, DAST, template smoke, external-consumer,
  agent-governance, and documentation link validation jobs are green for the
  release-candidate commit.
- [ ] The non-publishing package workflow produces the expected packages,
  SBOMs, hash manifest, and package and SBOM provenance attestations for
  maintainer review.
- [ ] The protected `v7.5.10` tag workflow passes the locked template restore
  and build against the exact tag-built packages before attestation or
  publication.
- [ ] The tag will be created from the validated commit already merged to
  protected `main`, after CI on that merge commit has completed.

## Post-publish evidence

- [ ] All eleven packages are visible on NuGet.org at `7.5.10` with expected
  metadata, README content, icons, repository commit data, and repository
  signatures.
- [ ] The post-publication quality workflow verifies the primary NuGet.org
  repository signature for every downloaded package.
- [ ] The GitHub Release contains packages, symbols, SBOMs, manifests, hashes,
  release notes, provenance evidence, and one Sigstore bundle per `.nupkg`.
- [ ] Source Link, GitHub attestation, Sigstore identity, digest, and negative
  verification checks pass against the exact published artifacts.
- [ ] The documentation site publishes the `7.5.10` release pages and sitemap.

See also:

- [7.5.10 Release Notes](release-notes-7510.md)
- [7.5.10 Consumer Verification Guide](consumer-verification-7510.md)
- [Stable Release Validation](release-validation.md)
- [Supply Chain and Provenance](supply-chain-provenance.md)
- [API Compatibility and SemVer](api-compatibility-and-semver.md)
