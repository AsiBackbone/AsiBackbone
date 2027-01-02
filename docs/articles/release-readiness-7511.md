# AsiBackbone 7.5.11 Release Readiness Record

Release date: 2027-01-01

This maintenance patch compiles documentation C# examples in CI, corrects two examples that did not build, and refreshes the .NET SDK pin and optional sample and repository tooling.

This record tracks checks before tagging, during publication and after release. Do not create `v7.5.11` or publish packages
until the release-preparation pull request is merged to protected `main` and
the required hosted checks pass on the release candidate. Check each item only
when its evidence exists.

## Version and compatibility boundary

- [x] `Directory.Build.props` resolves package version `7.5.11`.
- [x] `AssemblyVersion` remains `7.0.0.0` and `FileVersion` is `7.5.11.0`.
- [x] `CITATION.cff` and `.zenodo.json` report version `7.5.11`, release date
  `2027-01-01`, and canonical product title `AsiBackbone`.
- [x] Template fallback package references and the five-minute evaluator use
  `7.5.11`.
- [x] Tracked NuGet lock files are refreshed for the `7.5.11` in-repository
  graph.
- [x] Documentation publication state identifies `7.5.11` as released and
  current for the stable tag candidate.
- [x] The committed API baseline records `7.5.11` with no stable API change.

## Compatibility and release-security review

- [x] No public signature, durable schema, canonical wire value, package ID,
  namespace, target framework, documented default, runtime decision behavior,
  or binary assembly identity change exists relative to `v7.5.10`.
- CI compiles the C# examples in the README, the API gating quickstart, and
  three ASP.NET Core integration pages against the repository's source (#1027).
- Corrected two documentation examples that did not compile: the quickstart's
  policy marker and the integration boundary page's storage registration.
- The repository SDK pin advances from 10.0.400 to 10.0.405, and the packed
  consumer smoke tests use Microsoft.AspNetCore.TestHost 10.0.16 (#1029).
- The optional Aspire sample uses MessagePack 4.1.2 (#1029), and coverage
  reporting uses dotnet-reportgenerator-globaltool 5.6.4 (#1028).
- The Web API template now references AsiBackbone 7.5.11 and includes
  the corresponding lock file. Library source, third-party dependency
  minimums, public APIs, durable schemas, runtime decision behavior and
  the net10.0 target remain unchanged. File version advances to 7.5.11.0
  while assembly identity remains 7.0.0.0.

## Local release-candidate validation

- Locked Release restore and build passed with zero warnings and errors.
- The solution test run passed 2,255 tests with 14 skips and zero failures.
- Version, tag and documentation release claims passed validation.
- All eleven packages passed metadata validation and generated SPDX SBOMs.
- The template lock was regenerated against the local `7.5.11` packages.
- Both generated host styles built without warnings. The external consumer
  smoke test and all six stable package integration tests passed.
- Strict DocFX generation and all ten managed API comparisons passed.
  Local documentation link and URL continuity checks passed. Published-site
  URLs were not reachable from the preparation environment, so the hosted
  link validation job must confirm them.
- The C# documentation examples matched their pages and compiled.

## Hosted evidence required before tagging

- [ ] CI, stable release validation, CodeQL, dependency review, dependency
  scanning, provider-contention, DAST, template smoke, external-consumer,
  agent-governance, and documentation link validation jobs are green for the
  release-candidate commit.
- [ ] The non-publishing package workflow produces the expected packages,
  SBOMs, hash manifest, and package and SBOM provenance attestations for
  maintainer review.
- [ ] The tag will be created from the validated commit already merged to
  protected `main`, after CI on that merge commit has completed.

## Tag workflow checks before publication

- [ ] The protected `v7.5.11` tag workflow passes the locked template restore
  and build against the exact tag-built packages before attestation or
  publication.

## Post-publish evidence

- [ ] All eleven packages are visible on NuGet.org at `7.5.11` with expected
  metadata, README content, icons, repository commit data, and repository
  signatures.
- [ ] The post-publication quality workflow verifies the primary NuGet.org
  repository signature for every downloaded package.
- [ ] The GitHub Release contains packages, symbols, SBOMs, manifests, hashes,
  release notes, provenance evidence, and one Sigstore bundle per `.nupkg`.
- [ ] Source Link, GitHub attestation, Sigstore identity, digest, and negative
  verification checks pass against the exact published artifacts.
- [ ] The documentation site publishes the `7.5.11` release pages and sitemap.

See also:

- [7.5.11 Release Notes](release-notes-7511.md)
- [7.5.11 Consumer Verification Guide](consumer-verification-7511.md)
- [Stable Release Validation](release-validation.md)
- [Supply Chain and Provenance](supply-chain-provenance.md)
- [API Compatibility and SemVer](api-compatibility-and-semver.md)
