# Changelog

All notable changes to this project are documented in this file.

This project follows the spirit of [Keep a Changelog](https://keepachangelog.com/) and adheres to [Semantic Versioning](https://semver.org/spec/v2.0.0.html).

## [Unreleased]

### Changed

- **Breaking (8.0):** Endpoint-governance middleware now requires governance metadata by default (#965). Intentional
  public or health endpoints can use `AllowMissingGovernanceMetadata()`; staged migrations can set
  `RequireGovernanceMetadata = false`. Exercised permissive metadata, missing-provider, and trusted-correlation-header
  paths emit structured warnings when logging is available. Missing-policy-evaluator compatibility mode continues
  through capability and audit stages, and missing-audit-sink compatibility mode preserves non-executable decisions.
  Middleware placement, execution outside the HTTP pipeline, and durable audit remain host responsibilities. See
  [Upgrade from 7.x to 8.0](docs/articles/upgrade-700-to-800.md).

### Removed

- **Breaking (8.0):** Removed the three public compatibility members deprecated in `7.1.0` (#929). See [Upgrade from 7.x to 8.0](docs/articles/upgrade-700-to-800.md).
  - `CapabilityGrantValidationOptions.CreateExecutionBoundary(...)` (`ASIB901`). It already failed closed; use
    `CreateBoundExecutionBoundary(CapabilityGrantBindingExpectations, ...)`.
  - `GovernanceSignatureInput.CreateLegacy(string)` (`ASIB902`). Use `CreateV1(...)`. Verification of evidence signed
    before 6.0 through `VerificationPolicyContext.WithLegacySignatureInputAllowed()` is unchanged; the verifier builds
    the hash-only input internally.
  - `GovernanceOutboxDrainWorkerOptions.RetryClock` (`ASIB903`). The hosted outbox drain worker reads the registered
    `TimeProvider` exclusively, and `Validate()` no longer checks a clock delegate.

  The public API baselines drop exactly these members, and exact `CP0002` entries in the Core and ASP.NET Core
  `CompatibilitySuppressions.xml` files record them as intentional 8.0 breaks. Package validation stays enabled for all
  other changes. Obsolete-member tests and every `ASIB901`–`ASIB903` suppression are removed; replacement,
  pre-6.0 verification, and `TimeProvider` drain-clock coverage is kept.

## [7.5.11] - 2027-01-01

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

## [7.5.10] - 2026-12-25

- Microsoft.Extensions.Options and Microsoft.Extensions.DependencyInjection
  advance from 10.0.15 to 10.0.16. Review direct pins in consuming projects.
- The optional Aspire sample uses YamlDotNet 18.1.2 for GHSA-r5w3-c3gf-w53h
  and Aspire.Hosting.AppHost and Aspire.Hosting.Dotnet 17.0.2.
- Entity Framework Core tests use System.Security.Cryptography.Pkcs 10.0.16.
  CI action pins were refreshed and Dependabot skips Roslyn feature updates.
- Public APIs, durable schemas, runtime decision behavior and the net10.0
  target remain unchanged. File version advances to 7.5.10.0 while assembly
  identity remains 7.0.0.0.

## [7.5.9] - 2026-12-19

`7.5.9` is a backward-compatible security-validation, dependency, test-tooling, and workflow maintenance patch for
the stable `7.x` package family. It improves ZAP DAST result interpretation and fail-closed disposition matching,
services shipped EF Core and logging dependencies within .NET 10, and updates optional sample and repository tooling.

### Changed

- Improved ZAP DAST job summaries with instance-based severity totals, a verdict derived from the same result as the
  process exit status, separately reported scope and scanner checks, and safe explanations for applied, unused, and
  expired dispositions (#1008). Optional confidence and empty-evidence conditions now fail closed when scanner fields
  are missing or change, and summaries redact query values, credentials, payloads, cookies, and response evidence.
- Updated the shipped Entity Framework Core dependency family from 10.0.15 to 10.0.16 and
  `Microsoft.Extensions.Logging.Abstractions` from 10.0.15 to 10.0.16 (#1009). These patch updates remain within the
  supported .NET 10 dependency line.
- Updated repository test and quality tooling: `Microsoft.NET.Test.Sdk` from 18.12.0 to 18.13.0 (#1010),
  `dotnet-reportgenerator-globaltool` from 5.6.2 to 5.6.3 (#1011), and `dotnet-stryker` from 5.1.0 to 5.2.0 (#1012).
- Updated MessagePack from 3.1.12 to 4.1.1 in the optional Aspire sample only (#1013). No shipped
  `AsiBackbone.*` package declares MessagePack as a dependency.
- Updated pinned CodeQL Action revisions from 4.39.5 through 4.39.7 in CI, Scorecard, and dependency-scanning
  workflows (#1014 and release preparation). Version 4.39.7 addresses the upstream token-exposure advisory; no
  workflow permissions or analysis scope were broadened.

### Compatibility

- No stable public signature, durable schema, canonical wire value, package ID, namespace, target framework,
  documented default, runtime decision behavior, or binary assembly identity changes in this patch.
- Shipped EF Core and logging dependency declarations advance by patch within .NET 10. Package IDs, the `net10.0`
  target, and `AssemblyVersion` `7.0.0.0` remain unchanged. Package and file versions advance to `7.5.9` and
  `7.5.9.0`.

## [7.5.8] - 2026-12-12

`7.5.8` is a backward-compatible development-dependency, documentation-tooling, sample-hosting, and workflow
maintenance patch for the stable `7.x` package family. It services xUnit test tooling, Aspire AppHost tooling, DocFX
and report generation, aligns the custom DocFX layout with the pinned template, and refreshes release-runner hardening.

### Changed

- Updated `xunit.runner.visualstudio` from 4.0.1 to 4.0.2 and `xunit.v3` from 4.0.3 to 4.0.4 for repository tests
  (#1000). These are test-only dependencies and do not alter shipped package dependency declarations.
- Updated the Aspire AppHost and .NET hosting packages from 17.0.0 to 17.0.1 for the optional Aspire sample
  (#1001, #1002). The sample lock files were refreshed; no `AsiBackbone.*` runtime package gained an Aspire
  dependency.
- Updated DocFX from 2.81.0 to 2.82.0 and aligned the custom modern-template override with the pinned upstream
  template (#1003). The layout now preserves DocFX 2.82 right-to-left document direction and stylesheet selection,
  localized navigation labels, and additional localization metadata while retaining the repository's canonical,
  social, structured-data, accessibility, and Content Security Policy additions.
- Updated `dotnet-reportgenerator-globaltool` from 5.6.1 to 5.6.2 (#1004).
- Updated the pinned `step-security/harden-runner` action from 2.23.0 to 2.24.0 in package publication and stable
  release validation workflows (#1005). Egress policy remains in audit mode.

### Compatibility

- No stable public signature, durable schema, canonical wire value, package ID, namespace, target framework,
  documented default, shipped runtime dependency declaration, runtime decision behavior, or binary assembly identity
  changes in this patch.
- Package IDs, the `net10.0` target, and `AssemblyVersion` `7.0.0.0` remain unchanged. Package and file versions
  advance to `7.5.8` and `7.5.8.0`.

## [7.5.7] - 2026-12-05

`7.5.7` is a backward-compatible security-validation, release-policy, documentation, and dependency maintenance
patch for the stable `7.x` package family. It preserves public APIs, durable schemas, canonical wire values, package
IDs, target framework, documented defaults, runtime decision behavior, shipped runtime dependency declarations, and
binary assembly identity.

### Added

- Added an OWASP ZAP DAST smoke job for the runnable plain ASP.NET Core sample and a disposable host generated from
  the workflow-produced template package. Both targets are loopback-only, plans are checked in and validated, and
  reports are retained briefly. The job started as a passive, report-only baseline (#986); the next entry records the
  rollout that made it enforcing.
- Completed the staged OWASP ZAP DAST rollout: both plans now seed read-only routes with a passive-scan canary, run a
  five-minute active scan limited to a reviewed rule allowlist, and export every requested URL. A new alert gate fails
  CI on scope violations, a missing canary, or unsuppressed Medium or High alerts, honoring only narrow, dated,
  reviewed dispositions. The plain sample's stateful `/sample/decision` route is analyzed passively but never
  attacked. The plan validator now enforces the active-scan bounds, allowlist, and reviewed exclusions (#986).
- Hardened the DAST plan validator (`scripts/Validate-DastPlans.ps1`) so a plan edit cannot weaken the scan while CI
  stays green (#986):
  - the plan skeleton is fixed (top level `env` then `jobs`; `env` holds only `contexts` and `parameters`), so no
    `proxy` or `vars` mapping can reroute or reparameterize the scanner;
  - every setting must sit at its reviewed place in canonical block-style YAML, duplicate keys are rejected, and
    unlisted ZAP options such as an active-scan `url`, `user`, or named `policy` are refused;
  - failure handling is pinned (`failOnError: true`, `continueOnFailure: false`), so any job error fails the plan;
  - every reviewed active rule must stay listed with a `low` or `medium` threshold, the default threshold stays
    `"off"`, and the active-scan strength must be `low`;
  - durations match the documented limits (5 minutes per active scan, 1 minute per rule, 2 minutes for the spider and
    passive-scan wait), and the spider must bound depth, children, and threads and refuse cookies;
  - contexts and the spider start only at the origin root, and requestor seeds may not reach a reviewed exclusion or
    exceed 8 URLs.
- Hardened the DAST alert gate (`scripts/Test-DastAlertGate.ps1`): it rejects reports or disposition files that repeat
  a JSON property, and dispositions may be dated at most 180 days ahead so none is permanent in practice (#986).
- Hardened the DAST job runtime (#986):
  - `eng/dast/run-zap-plan.sh` runs each target only with its own plan (`.zap/<target>.yaml`) and accepts only the
    `Medium` threshold;
  - the scanner container is capped at 4 GB of memory with no swap, 2 CPUs, and 1,024 processes;
  - both targets run under a 512 MiB .NET heap ceiling, and each scan step fails if its target exited during the scan.
- The documentation site now declares the organization's shared `<meta>` Content Security Policy (landing-page
  standard 3.3.0) immediately after `<meta charset>` in the DocFX layout override. `Validate-LandingPage.ps1` requires
  the exact policy in the override and on every built page except generator reports and DocFX `toc.html` fragments. It
  also fails when an executable inline script, including the rendered DocFX theme bootstrap, is not covered by the
  policy's hash, when a page uses inline event handlers or `javascript:` URLs, or when `_googleAnalyticsTagId` is set
  (#990).

### Changed

- Adopted the organization release artifact signing and supply-chain trust policy (AsiBackbone/.github#83) in the
  [NuGet Package Signing Decision Record](docs/articles/nuget-package-signing-decision.md). Native NuGet author
  signing is not required. The record keeps the 2026-09-20 deferral as superseded history, discharges its
  2027-03-31 / first `8.0.0` release candidate review deadline, and records the owner, rationale, residual risks,
  consumer limitations and event-driven reconsideration triggers. It corrects the earlier wording that implied the
  packages are unsigned or fail every signed-dependency policy: the packages NuGet.org serves are repository-signed,
  and only a policy that requires an AsiBackbone author certificate is not satisfied. `SECURITY.md`, the README,
  the maintainer guide, the supply-chain, release-validation, regulated-storage and managed-key articles, and the
  documentation inventory describe the NuGet.org repository signature, Sigstore bundles, provenance and author
  signing as separate signals. After publication, the `Publish Quality Reports` workflow now also runs
  `dotnet nuget verify --all -v n` on every package it downloads from nuget.org, fails unless each package's primary
  signature is a verified nuget.org repository signature from `CN=NuGet.org Repository by Microsoft`, and records the
  SDK version, runner platform, and per-package results in its job summary, even when a package fails
  (`scripts/Validate-Source-Link-commit-metadata.ps1 -VerifyRepositorySignature`). An offline `-SelfTest` covering
  author-signed, wrong-index, wrong-signer and failed cases runs in CI. Release validation requires that
  passing run before a release is complete. New release evidence records the posture and names the post-publication
  check without claiming its results; `scripts/Test-ReleaseEvidence.ps1` checks both. The root `nuget.config` comment
  no longer calls the packages unsigned. Protected publishing, provenance, Sigstore identity
  checks and negative tests are unchanged, the `8.0.0` gates in #967 stay open, and historical release notes,
  readiness records and artifacts are not rewritten (#994).
- Refreshed pinned GitHub Actions used by CI, package publication, Scorecard, dependency scanning, and workflow
  security. Microsoft.CodeAnalysis.Analyzers and Microsoft.CodeAnalysis.CSharp remain on 5.9.0 so the shipped analyzer
  continues to load under the compiler in the supported .NET 10 SDK (#997, #998).

### Fixed

- The documentation landing-page validator now requires the Content Security Policy element inside `<head>`
  (browsers ignore one elsewhere), classifies a script's `src` only after removing control characters and spaces as
  URL parsing does (so `&#x1f;https://...` is no longer treated as relative), and finds the DocFX theme script
  among real `<script>` elements rather than by raw text, so a copy in a comment or `<textarea>` does not count.
  External script sources are compared by parsed origin, so same-origin forms such as
  `https://asibackbone.github.io?x=1` or an explicit `:443` pass while userinfo or lookalike hosts fail.
  `javascript:` values are now checked only in attributes that hold a URL (for example `href`, `src`,
  `formaction`, `data`, `poster` or `xlink:href`), so text such as `data-example="javascript:..."` no longer fails.
  Content inside `<template>`, `<svg>` or `<math>` no longer counts toward the head, the policy or the theme script,
  and script URLs are normalized exactly as the URL parser does (a space inside the host stays invalid).
  The fixes came from review of AsiBackbone/ReferenceApplication#202 and follow up #990.
- The documentation landing-page validator no longer treats `<!--` inside a quoted attribute value as a comment
  opener, which let it skip any later inline script, event handler or second policy element. The same applies to
  `<!--` inside text elements such as `<textarea>`, `<title>` and `<style>`, whose content is now read as text, while
  attributes on their opening tags are still checked. It also now decides which
  `<script>` elements the Content Security Policy governs by the HTML standard's type rules. Data blocks such as
  `text/plain` or `text/template` are skipped. Classic scripts, modules, inline import maps and speculation rules are
  still checked. Types are compared by MIME essence, so `text/javascript; charset=utf-8` is checked too, which is
  deliberately stricter than the standard's whole-string match. Both fixes came from review of the Template's port (AsiBackbone/NetCoreApplicationTemplate#774) and
  follow up #990.
- A timed-out or cancelled DAST scan step left the ZAP scanner container running, because GitHub stops only the
  `docker run` client. `run-zap-plan.sh` now names each scanner container per target and the unconditional cleanup
  step removes it, failing if it remains. Forced target-crash, step-timeout, and cancellation runs confirmed that no
  target process, scanner container, or temporary state is left behind (#986).
- The plain ASP.NET Core sample now sends `X-Content-Type-Options: nosniff` on every response, and its SQLite
  `DbContext` stores `DateTimeOffset` values as sortable binary so `GET /sample/ledger/{correlationId}` no longer fails
  with `500`. Both defects were found by the DAST baseline. Delete an existing local `asi-backbone-sample.db` so the
  sample recreates it with the converted columns (#986).
- Corrected the ASP.NET Core mutation-test report configuration after the Acknowledgments test namespace rename, so
  the report again targets the current test assembly paths (#996).

### Compatibility

- Package IDs, public APIs, durable schemas, canonical wire values, documented defaults, runtime decision behavior,
  shipped runtime dependency declarations, the `net10.0` target, and `AssemblyVersion` `7.0.0.0` remain unchanged.
  Package and file versions advance to `7.5.7` and `7.5.7.0`.

## [7.5.6] - 2026-11-27

`7.5.6` is a backward-compatible governance, dependency, documentation, and release-validation maintenance patch for
the stable `7.x` package family. It preserves public APIs, durable schemas, canonical wire values, package IDs, target
framework, documented defaults, runtime decision behavior, and binary assembly identity.

### Added

- Added four read-only repository assurance-agent profiles for security, architecture, quality, and release review,
  plus maintainer guidance and a fail-closed validator with regression self-tests. Human maintainers retain merge,
  release, publication, deployment, settings, secret, and security-response authority (#970, #971).
- Added an external-consumer analyzer probe that must observe `ASIB001` from the packed analyzer before proving the
  corrected consumer builds cleanly. This guards against a package restoring while Roslyn silently cannot execute an
  analyzer compiled against a newer compiler assembly (#984).
- Added a locked template smoke gate to the protected package workflow after packing and before attestation or
  publication. The gate restores both generated host styles against the exact packages built by that workflow,
  preventing stale embedded package hashes from reaching publication.

### Changed

- Established a proposal-first contribution workflow and organization discussion guidance. Public proposals may be
  prepared with AI assistance, but responsibility, duplicate checks, disclosure, and human-maintainer decision
  authority remain explicit (#963, #972-#977).
- Reworked the README and documentation homepage entry points with a plain-language project overview and clearer
  routes for evaluators, adopters, integrators, contributors, and maintainers (#964).
- Updated the Aspire AppHost sample from 13.6.5 to 17.0.0, added its split `Aspire.Hosting.Dotnet` dependency, updated
  Npgsql.EntityFrameworkCore.PostgreSQL from 10.0.3 to 10.0.4, coverlet.MTP from 10.1.0 to 10.1.1, ReportGenerator
  from 5.6.0 to 5.6.1, and refreshed pinned GitHub Actions. These are sample, test, tool, and workflow dependencies;
  shipped `AsiBackbone.*` runtime dependency declarations are unchanged (#978-#980, #982, #983).
- Kept Microsoft.CodeAnalysis.Analyzers and Microsoft.CodeAnalysis.CSharp on 5.9.0 so the shipped analyzer references
  the same compiler assembly version as .NET SDK 10.0.404 (#981, #984).

### Compatibility

- Package IDs, public APIs, durable schemas, canonical wire values, documented defaults, runtime decision behavior,
  shipped runtime dependency declarations, the `net10.0` target, and `AssemblyVersion` `7.0.0.0` remain unchanged.
  Package and file versions advance to `7.5.6` and `7.5.6.0`.

## [7.5.5] - 2026-11-21

`7.5.5` is a backward-compatible .NET 10 dependency, documentation, and release-reliability maintenance patch for the
stable `7.x` package family. It services framework dependencies, corrects assembly informational versions, hardens
release runners, and strengthens documentation validation without changing public APIs, durable schemas, canonical
wire values, package IDs, target framework, documented defaults, runtime decision behavior, or binary assembly
identity.

### Security

- Release jobs in `publish-packages.yml` and `release-validation.yml` now start with
  `step-security/harden-runner` in egress audit mode, following the organization's release runner-hardening policy
  (AsiBackbone/.github#46). It records each release run's network connections, processes, and file changes; it does
  not block them (#942).

### Fixed

- Package assemblies now report `InformationalVersion` as `<version>+<commit>`. `Directory.Build.props` set it to
  `$(Version)+$(RepositoryUrl)` before `RepositoryUrl` was defined, so assemblies reported `<version>+.<commit>`.
  The property is now left to the SDK default; Source Link still records the repository. Repository tests guard the
  property and the built value (#938).

### Changed

- Link validation no longer sends Zenodo archive DOIs through Lychee. Zenodo intermittently times out or returns 
  HTTP 500 to automated requests, which failed the push for #86 on DOI links it did not change. A dedicated step 
  resolves every Zenodo DOI in the Markdown with bounded retries: it fails scheduled and manual runs, so an archive 
  that stops resolving is still reported, and only warns on pull request and push runs.
- Current documentation was reviewed page by page against the published release, the public API baselines, and the
  implementation (#945). Capability Grant Hardening no longer describes the omitted-options
  `CapabilityGrantValidator.ValidateAsync` path as permissive: it has denied with
  `capability.validation-options-required` since 5.0.0. Schema Versioning documents the schema-stamped
  `CapabilityGrant` and the EF Core use store. Quality Reports no longer lists closed issues as tracked work. Deeper
  pages stop naming the current release or an earlier major line as current, label introduction versions as history,
  use the current capability-grant vocabulary and the AsiBackbone spelling, and route release discovery to Releases &
  Compatibility. The release-claim validator also rejects stale "stable `N.x` package line" prose. The Post-7.5.4
  Documentation Currency Review records the inventory, findings, retained version references, and follow-up.
- `CODE_OF_CONDUCT.md` is now identical to the AsiBackbone organization Code of Conduct (Contributor Covenant 2.1),
  so every AsiBackbone repository carries the same text and reporting contact. The statement that AsiBackbone also
  adheres to the .NET Foundation Code of Conduct moved to `GOVERNANCE.md`.
- Updated Entity Framework Core, Microsoft.Extensions.DependencyInjection,
  Microsoft.Extensions.Logging.Abstractions, Microsoft.Extensions.Options, and
  System.Security.Cryptography.Pkcs from 10.0.14 to 10.0.15 while retaining the `net10.0` target. Dependabot now
  ignores framework-coupled .NET 11 major updates so the supported .NET 10 line continues receiving compatible
  servicing updates.
- Kept Microsoft.CodeAnalysis.Analyzers and Microsoft.CodeAnalysis.CSharp on 5.9.0 so the shipped analyzer remains
  loadable by the compiler included with the .NET 10 SDK.
- Updated Microsoft.NET.Test.Sdk from 18.11.0 to 18.12.0, xunit.v3 from 4.0.2 to 4.0.3, ReportGenerator from 5.5.12
  to 5.6.0, and dotnet-stryker from 5.0.0 to 5.1.0.

### Compatibility

- Package IDs, public APIs, durable schemas, canonical wire values, documented defaults, runtime decision behavior,
  the `net10.0` target, and `AssemblyVersion` `7.0.0.0` remain unchanged. Package and file versions advance to `7.5.5`
  and `7.5.5.0`.

## [7.5.4] - 2026-11-14

`7.5.4` is a backward-compatible supply-chain and validation maintenance patch for the stable `7.x` package family.
It adds Sigstore keyless signatures for GitHub release build packages, advances Aspire sample hosting, refreshes
GitHub Actions, and strengthens package compatibility validation without changing public APIs, durable schemas,
canonical wire values, package IDs, target framework, documented defaults, runtime decision behavior, declared
runtime dependency minimums, or binary assembly identity.

### Added

* Added Sigstore keyless signatures for released NuGet build packages
  ([#933](https://github.com/AsiBackbone/AsiBackbone/issues/933)). On a tag push, the protected `package-publish`
  job signs every validated `.nupkg` with `cosign sign-blob` through GitHub Actions OIDC before NuGet publication, and
  the release-evidence job attaches one `<package-file>.sigstore.json` bundle per package to the GitHub release.
  `scripts/Assert-SigstorePackageBundles.ps1` verifies every bundle against the exact `publish-packages.yml`
  release-tag identity, GitHub Actions OIDC issuer, repository, ref, commit, and trigger, and requires tampered,
  untrusted-identity, and swapped-bundle cases to fail. It runs before publication and again on packages and bundles
  downloaded anonymously from the published release. `scripts/New-ReleaseEvidence.ps1` now requires a bundle for every
  package and writes `release-evidence-manifest.json` schema version 2 with bundle digests and the signer identity.
  `scripts/Test-SigstorePackageBundles.ps1` exercises the verification rules in CI. The supply-chain, security,
  release-validation, and signing-decision documentation distinguish Sigstore release-artifact signatures, GitHub
  build provenance, NuGet.org repository signatures, and the still-deferred NuGet author signing. Public APIs, runtime
  signing, and `AsiBackbone.Signing.ManagedKey` are unchanged.

### Changed

* Updated `Aspire.Hosting.AppHost` from `13.6.4` to `13.6.5` and refreshed both platform-specific AppHost lock files.
  This is sample-host tooling and does not change the dependencies declared by the shipped `AsiBackbone.*` packages.
* Refreshed pinned GitHub Actions used by CI, release validation, documentation publication, dependency scanning,
  Scorecard analysis, and quality-report publication.
* Moved package compatibility validation from the historical `5.1.0` baseline to the published `7.5.3` packages and
  removed the suppressions that recorded intentional 5.x-to-7.x breaks. Package validation now directly protects the
  complete stable 7.x surface while the DocFX API baseline continues to guard public signatures.

## [7.5.3] - 2026-11-06

`7.5.3` is a backward-compatible maintenance patch for the stable `7.x` package family. It improves package
discovery, evaluation guidance, terminology and documentation validation, visual identity, and repository tooling
without changing public APIs, durable schemas, canonical wire values, package IDs, target framework, documented
defaults, runtime decision behavior, or binary assembly identity.

### Changed

* The README "Choose your path" table now describes ReferenceApplication as stable `1.x` instead of pre-release,
  matching its prepared `1.0.0` release.
* Added a five-minute evaluator path to the README. `samples/FiveMinuteEvaluator/evaluate.cs` is a single-file app on
  the published `AsiBackbone.Core` package in which one host-owned constraint allows one request and blocks another,
  and only the allowed request reaches host code. The First 15 Minutes walkthrough remains the adoption route. The
  version-consistency validator enforces the evaluator's package pin, and the external consumer smoke test runs it
  against locally packed packages.
* The README's "Choose your path" now gives Learning, NetCoreApplicationTemplate, ReferenceApplication, and this
  repository distinct roles. A new "Feedback that helps most now" section links the Q&A, Ideas, and Architecture &
  Integration discussion categories with concrete questions, next to the support and non-certification boundaries.
* Reviewed repository and NuGet package metadata as one discovery surface and recorded the result in the
  [Package Discovery Metadata Review](docs/articles/package-discovery-metadata-review.md). `AsiBackbone.Core` adds
  the `policy-as-code` tag and names policy evaluation, decision receipts, and capability grants in its description,
  starting with the next packed release. `Validate-NuGetPackageMetadata.ps1` now requires the reviewed discovery
  vocabulary so release work cannot silently drop it.
* Replaced the documentation logo, icon sizes, favicon, NuGet package icon, and README/social preview with the
  governance-spine glyph from the AsiBackbone glyph family. File names and image dimensions are unchanged; the
  superseded `docs/images/asibackbone-icon.svg` source is removed.

### Fixed

* Advanced the current published release-notes and consumer-verification destinations in
  `eng/docs/cross-repository-links.json` from the superseded `7.5.1` pages to the `7.5.2` pages, matching the local
  current release destinations ([#913](https://github.com/AsiBackbone/AsiBackbone/issues/913)).
  `scripts/Validate-DocumentationLinks.ps1` now reads `publication.latestPublishedVersion` from
  `eng/documentation-release-claims.json` and fails when an entry marked with `currentReleaseDocument` targets or
  labels any other version, when the local and published current destinations disagree, or when another entry
  targets a version-specific release page without declaring `"historical": true`.
  `scripts/Test-DocumentationLinks.ps1` exercises these rules against fixtures in the version consistency workflow.
* Changed the `CITATION.cff` and `.zenodo.json` title from the legacy spelling "ASI Backbone" to the canonical product
  name `AsiBackbone`, so Zenodo records for future releases use the canonical name
  ([#914](https://github.com/AsiBackbone/AsiBackbone/issues/914)). `scripts/Validate-VersionConsistency.ps1` now fails
  when either title differs from `AsiBackbone`, including by letter case, or when the two titles disagree. The release
  readiness guide documents how to correct the metadata of an already published Zenodo record without changing its
  archived files, version, creators, or DOI relationships.
* Aligned current-facing summaries with the 7.0 vocabulary
  ([#915](https://github.com/AsiBackbone/AsiBackbone/issues/915)). The README's `AsiBackbone.Core` package summary now
  describes capability grants and their signed capability grant token transport encoding instead of capability-token
  abstractions, the Analyzers and Entity Framework Core package READMEs describe acknowledgment requests and responses
  (noting the retained `AsiBackboneHandshake*` table names), and the `AsiBackbone.Core` package adds the
  `capability-grant` NuGet tag alongside `capability-token`. The new `scripts/Validate-CurrentTerminology.ps1` checks
  the README, documentation homepage, package READMEs, package metadata, and citation metadata for legacy capability
  token, audit residue, and handshake wording against `eng/docs/current-terminology.json`, which lists each retained use
  with its reason. Historical, compatibility, and generated documentation is not scanned.
  `scripts/Test-CurrentTerminology.ps1` exercises the check against fixtures, and both run in the version consistency
  workflow.

## [7.5.2] - 2026-10-25

`7.5.2` is a backward-compatible dependency maintenance patch for the stable `7.x` package family.
Public APIs, durable schemas, canonical wire values, package IDs, target framework, documented defaults,
and binary assembly identity remain unchanged. Declared Microsoft package dependency minimums advance to `10.0.14`.

### Changed

* Updated dependencies from `10.0.13` to `10.0.14`, and refreshed the affected package lock files.
  * Updated `Microsoft.EntityFrameworkCore`
  * Updated `Microsoft.EntityFrameworkCore.InMemory`
  * Updated `Microsoft.EntityFrameworkCore.Relational`
  * Updated `Microsoft.EntityFrameworkCore.Sqlite`
  * Updated `Microsoft.EntityFrameworkCore.SqlServer`
  * Updated `Microsoft.Extensions.DependencyInjection`
  * Updated `Microsoft.Extensions.Logging.Abstractions`
  * Updated `Microsoft.Extensions.Options`
  * Updated `System.Security.Cryptography.Pkcs`
* Updated `Aspire.Hosting.AppHost` from `13.6.2` to `13.6.4` and `FsCheck` from `3.5.0` to `3.6.0`, and refreshed
  the affected package lock files.

## [7.5.1] - 2026-10-24

`7.5.1` is a backward-compatible patch release for the stable `7.x` package family. It strengthens production-signing
guidance, host-enforcement conformance evidence, and package dependency validation without changing public APIs,
package dependencies, durable schemas, canonical wire values, target framework, or binary assembly identity.

### Changed

* Recorded the decision to keep NuGet central transitive pinning disabled for the package family in the
  [Central Transitive Pinning Decision Record](docs/articles/central-transitive-pinning-decision.md)
  ([#902](https://github.com/AsiBackbone/AsiBackbone/issues/902)). Pinning would promote pinned transitive packages to
  explicit dependencies of the packages that pack them, turning repository implementation details into consumer
  constraints, while committed lock files and locked-mode restores already make repository builds reproducible.
  `Directory.Packages.props` now sets `CentralPackageTransitivePinningEnabled` to `false` explicitly.
* `Validate-NuGetPackageMetadata.ps1` now checks each generated package's dependency IDs and framework references
  against a reviewed list, package dependency versions against `Directory.Packages.props`, and AsiBackbone dependency
  versions against the package version, and fails unless transitive pinning is disabled. It runs in stable release
  validation on every pull request and in package publish.
* Contributor guidance now covers dependency changes: central versions, lock-file refresh, project-scoped lifts for
  vulnerable transitive packages, and review of shipped packages' declared dependencies.

### Documentation

* Added [Major Version History and Upgrade Cost](docs/articles/major-version-history.md)
  ([#903](https://github.com/AsiBackbone/AsiBackbone/issues/903)). For each major transition from `1.x` to `7.0` it
  records why the major boundary was taken, which surfaces broke, the migration work by category (package references,
  namespaces, other source changes, defaults, persisted data, signed artifacts, and custom extension code), whether
  the break was a security or correctness fix or a naming and identity cleanup, and the authoritative migration guide
  and release notes. It states the current stable line and support status of each prior line, and links the
  major-release spacing policy. The documentation home, Releases & Compatibility, API Compatibility and SemVer, and the
  README link to it.

### Compatibility

* No package dependency, public API, or runtime behavior changes. Setting the default value explicitly does not change
  the restore graph or the committed lock files.

## [7.5.0] - 2026-10-21

`7.5.0` is a backward-compatible minor release for the stable `7.x` package family. It restores end-to-end request
trace correlation for policy-evaluated ASP.NET Core endpoints and adds additive Core APIs for trace-aware evaluation
contexts and immutable decision copying. Package IDs, target framework, canonical wire values, and binary assembly
identity remain unchanged.

### Added

* `GovernanceEvaluationContext.TraceId` and a trace-aware constructor overload carry host trace correlation into Core
  policy evaluation. `IGovernanceEvaluationContext.TraceId` has a default `null` implementation so existing custom
  context implementations remain compatible.
* `GovernanceDecision.WithTraceId(...)` creates a decision copy with a normalized trace identifier while preserving
  outcome, reasons, correlation identifier, policy version, and policy hash.

### Fixed

* Policy-evaluated ASP.NET Core endpoint decisions now carry the request trace identifier into decision receipts,
  including decisions returned by custom policy and capability evaluators that omit it. Evaluator-supplied trace
  identifiers remain authoritative. ([#897](https://github.com/AsiBackbone/AsiBackbone/issues/897))

### Compatibility

* The existing four-argument `GovernanceEvaluationContext` constructor remains available, and existing custom
  `IGovernanceEvaluationContext` implementations compile unchanged.
* The default evaluator now stamps every decision it creates with the context trace identifier. The ASP.NET Core
  endpoint service backfills only a missing trace identifier, so a value supplied by a host evaluator is preserved.

## [7.4.0] - 2026-10-21

`7.4.0` is a backward-compatible minor release for the stable `7.x` package family. It adds production-oriented
public-key signature verification and durable, atomic EF Core capability-grant replay storage for multi-replica hosts.
Existing hosts are unchanged unless they opt in, and binary assembly identity remains `7.0.0.0`.

### Added

* `AsiBackbone.Signing.ManagedKey` now includes opt-in public-key signature verification with trusted key-version
  rotation, revocation, explicit RSA-PSS SHA-256 and ECDSA P-256 SHA-256 descriptors, PEM and JWK public-key parsing,
  stable failure codes, and `AddAsiBackboneKeySignatureVerification(...)` registration.
* `AsiBackbone.EntityFrameworkCore` now includes `EfCoreCapabilityGrantUseStore`, its host-owned model configuration,
  atomic cross-replica consumption, stopped and cancelled states, expiry-plus-skew retention and purging, and
  `AddAsiBackboneEfCoreCapabilityGrantUseStore<TDbContext>(...)` registration.

### Changed

* Updated `Aspire.Hosting.AppHost` from `13.6.1` to `13.6.2` and `FsCheck` from `3.4.0` to `3.5.0`, and refreshed
  the affected package lock files.

## [7.3.0] - 2026-10-20

`7.3.0` is a backward-compatible minor release for the stable `7.x` package family. It adds opt-in, request-bound
signed capability grants for ASP.NET Core endpoints, with signing, transport, replay protection, request binding, and
audit-correlation support. Existing hosts are unchanged unless they opt in, and binary assembly identity remains
`7.0.0.0`.

### Added

* An opt-in signed capability grant endpoint validator in `AsiBackbone.AspNetCore`
  ([#890](https://github.com/AsiBackbone/AsiBackbone/issues/890)). `AddAsiBackboneSignedCapabilityGrants(...)`, or
  `UseSignedCapabilityGrants(...)` on the builder facade, registers `SignedCapabilityGrantEndpointValidator`, which reads a
  `CapabilityGrantToken` from the request, binds the authenticated actor, endpoint operation and scopes, current policy
  version and hash, and request binding, and validates through `CapabilityGrantValidationOptions.CreateBoundExecutionBoundary`
  with proof and use consumption required. Every result other than `Valid` is denied, including the categories the core
  validator answers with `Defer`, `Escalate`, or `RequireAcknowledgment`. A valid grant preserves the current decision, so it
  never bypasses an acknowledgment challenge, and an existing denial is preserved without consuming the grant. An
  acknowledgment-required request is fully validated but consumes no use, so a single-use grant survives the challenge
  and is consumed by the acknowledged retry. Denials
  carry a stable reason code from `SignedCapabilityGrantReasonCodes`, one per `CapabilityGrantValidationCategory`. The host
  supplies the verification service, use store, issuer, audience, clock skew, and request-binding provider.
* `ICapabilityGrantRequestBindingProvider`, `CapabilityGrantRequestBinding`, and the built-in
  `FormFieldCapabilityGrantRequestBindingProvider` (`AddAsiBackboneFormFieldCapabilityGrantBinding(...)`), which binds the
  form fields excluding the antiforgery and token fields, and refuses forms with files and non-form bodies.
  `FormFieldCapabilityGrantRequestBindingProvider.CreateBinding(...)` computes the same value for issuers.
* `IEndpointCapabilityGrantFeature`. `DefaultEndpointGovernanceService` clears it before calling the capability
  validator and copies an accepted grant identifier into the decision receipt when the final decision is not denied.
* `IDecisionReceipt.CapabilityGrantId` (default `null`), `DecisionReceipt.CapabilityGrantId`,
  `DecisionReceipt.WithCapabilityGrantId(...)`, and `DecisionReceiptBuilder.WithCapabilityGrantId(...)`.
  `AuditLedgerRecord.FromDecisionReceipt(...)` uses the receipt's grant identifier for `CapabilityTokenId` when no explicit
  identifier is supplied.
* `GovernanceArtifactSigner.SignCapabilityGrantAsync(...)`, `CreateUnsignedCapabilityGrant(...)`, and
  `CreateSigningReadyCapabilityGrant(...)`. They sign under schema `2.0.0` by default so `MaxUseCount` is covered by the
  signature, and refuse to sign a use-limited grant under schema `1.0.0`.
* `CapabilityGrantToken`, a versioned (`asibcg1.`, format version `1`), size-limited transport encoding for
  `SignedGovernanceArtifact<CapabilityGrant>`. Decoding is strict, never throws for token content, and rebuilds the
  canonical payload and hash from the grant fields, so editing any field after signing fails verification.
* `LocalDevelopmentSigningOptions.RsaKeyPem`, a configured-key mode for `AsiBackbone.Signing.LocalDevelopment`, so
  processes configured with the same key verify each other's signatures and signatures survive a restart. A public key
  configures a verify-only provider.
* The [Signed Capability Grants at Endpoints](docs/articles/signed-capability-grants.md) article covers when to use
  signed grants or claims, issuance, the token format, reason codes, key rotation, and multi-replica replay storage.

### Compatibility

* All additions are opt-in and additive. Hosts that do not call the new registration extensions see no registration or
  behavior change, and hosts with a claim-backed `IEndpointCapabilityGrantValidator` are unaffected.
  `AddAsiBackboneSignedCapabilityGrants(...)` refuses to register when another `IEndpointCapabilityGrantValidator` is
  already registered.
* The canonical decision receipt payload includes `capabilityGrantId` only when a receipt carries a grant identifier.
  Receipts without one, including every receipt created before this release, hash exactly as before. Audit ledger record
  payloads are unchanged; they already bound `capabilityGrantId`.
* The capability grant token is a new serialized format. Its format version is independent of the grant's canonical
  payload schema version, and a decoder rejects any format version it does not know.

## [7.2.1] - 2026-10-18

`7.2.1` is a backward-compatible patch release for the stable `7.x` package family. It corrects endpoint-governance
capability enforcement without changing public APIs, package dependencies, durable schemas, canonical wire values,
or the binary assembly identity.

### Fixed

* ASP.NET Core endpoint governance no longer skips capability-grant validation for decisions that cannot proceed
  immediately. `DefaultEndpointGovernanceService` previously called the host's `IEndpointCapabilityGrantValidator`
  only for allowed and warning decisions, so an endpoint marked with both `[RequireCapabilityGrant]` and
  `[RequireAcknowledgment]` issued an acknowledgment challenge to an actor who lacked the required grant. The validator
  now runs for every decision that is not already denied, including acknowledgment-required, deferred, and
  escalation-recommended decisions, so a missing grant is denied before any challenge, deferral, or escalation flow
  begins ([#887](https://github.com/AsiBackbone/AsiBackbone/issues/887)). The fail-closed "capability validator
  missing" check applies to the same decisions.
* With `FailClosedWhenCapabilityValidatorMissing` set to `false`, a missing capability validator now skips only the
  capability check. Previously it ended evaluation with an allowed result, which bypassed the audit stage, so an
  endpoint that requested governance audit could run without a decision receipt sink even when
  `FailClosedWhenAuditSinkMissing` was `true`. The current decision now continues through audit, acknowledgment, and
  final result handling.

### Compatibility

* Hosts whose `IEndpointCapabilityGrantValidator` assumed it only received allowed or warning decisions should confirm
  it denies a missing grant, and otherwise preserves the current decision, for acknowledgment-required, deferred, and
  escalation-recommended decisions. Validators that return a denial for a missing grant and the current decision
  otherwise need no change.

## [7.2.0] - 2026-10-17

### Changed

* Renamed the `IDecisionReceipt` parameter of `IDecisionReceiptSink.WriteAsync(...)`,
  `InMemoryAuditLedger.WriteAsync(...)`, and `GovernanceTestDecisionReceiptSink.WriteAsync(...)` from `residue` to
  `receipt`, completing the 6.0 terminology change that renamed the same parameter on the decision-receipt factories
  and signing helpers. The interface and implementation documentation now describe recording a receipt. The member
  signatures, binary compatibility, and runtime behavior are unchanged, so compiled consumers and existing
  `IDecisionReceiptSink` implementations keep working without changes. Callers that pass the argument by name must
  update `residue:` to `receipt:`. Implementations may keep their own parameter name, but matching the interface avoids
  analyzer rule CA1725 where it is enabled. The serialized `audit_residue` and `audit-residue` wire values are
  unchanged.
* Renamed the parameters of `HostAccountabilityLifecycleEvent.ExecutionStarted(...)` and
  `HostAccountabilityLifecycleEvent.FromExecutionReceipt(...)` so each names the receipt it takes. The
  `IDecisionReceipt` parameter is now `decisionReceipt` (previously `residue`) on both methods, and the
  `GovernedOperationExecutionReceipt` parameter of `FromExecutionReceipt(...)` is now `executionReceipt` (previously
  `receipt`), which removes the ambiguity of two receipt types in one call. The host mutation accountability article's
  example now passes `decisionReceipt` and `executionReceipt`. As with the sink rename, signatures, binary
  compatibility, and behavior are unchanged; callers that pass these arguments by name must update `residue:` to
  `decisionReceipt:` and, for `FromExecutionReceipt(...)`, `receipt:` to `executionReceipt:`.
* Replaced the remaining "residue" wording in the `IDecisionReceipt`, `DecisionReceiptBuilder`, and
  `DecisionReceiptLifecycleEvent` XML documentation, and in local variable names in the ASP.NET Core endpoint
  governance service, the EF Core audit ledger store, and the `asibackbone-webapi` template, with "receipt". The
  `GovernanceArtifactPersistenceAnalyzer` message now asks hosts to persist "the decision receipt or outbox entry"
  instead of "audit/outbox residue", and its description says "acknowledgment outcomes" instead of "handshake
  outcomes". The diagnostic ID, severity, and trigger conditions are unchanged. Persisted column names, JSON property
  names, canonical payload keys, wire constants, and the enum wire names are unchanged.
* Updated centrally managed dependencies and refreshed the affected lock files. Final release versions include
  MessagePack 3.1.12, Microsoft.CodeAnalysis.Analyzers and Microsoft.CodeAnalysis.CSharp 5.9.0, EF Core and selected
  Microsoft.Extensions packages 10.0.13, Microsoft.NET.Test.Sdk 18.11.0, and xUnit.net 4.0.2 with
  xunit.runner.visualstudio 4.0.1. The Aspire AppHost sample uses Aspire.Hosting.AppHost 13.6.1.
* Updated pinned GitHub Actions used by repository automation, including CodeQL 4.39.0 and the latest pinned artifact
  upload and download maintenance releases.
* Added the ReferenceApplication integration walkthrough to the documentation ownership contract, global navigation,
  and Related projects section without changing AsiBackbone's authority over its package APIs and runtime behavior.
* Added XML documentation for the 99 previously inventoried public API documentation gaps and lowered the CS1591
  baseline ceilings to zero for `AsiBackbone.Analyzers` and `AsiBackbone.Core`. Public signatures and behavior are
  unchanged by the documentation work.

### Compatibility

* `7.2.0` retains the `AsiBackbone.*` package IDs, `net10.0` target, durable schemas, canonical wire values, runtime
  behavior, positional-call compatibility, and binary assembly identity `7.0.0.0`.
* Callers that use named arguments for the renamed receipt parameters must update those argument names. Existing
  compiled consumers, positional callers, and `IDecisionReceiptSink` implementations remain compatible.

## [7.1.1] - 2026-10-15

### Added

* Added the `Documentation Link Validation` workflow, which builds the DocFX site, applies the published-HTML metadata
  step, and runs Lychee over every generated page on documentation pull requests and pushes and weekly, checking links
  between pages and external HTTP(S) links. Absolute links to the site and to this repository resolve against the build
  under test. `lychee.toml` now retries transient failures and no longer accepts HTTP 429 as success; pull-request and
  push runs also tolerate HTTP 503, while scheduled runs stay strict. Requests to Microsoft Learn, which DocFX links
  for every referenced .NET type, are paced to one at a time and one second apart instead of being excluded, and the
  ISO standards catalog and HHS guidance links, which return HTTP 403 to automated clients, are excluded with that
  reason recorded. The private vulnerability reporting exclusion now matches its URL; it previously never matched. `scripts/Validate-DocumentationLinks.ps1` keeps its focused checks, and
  the contributor and release-validation guidance describe the crawl (#867).
* Added NuGet version and download badges to the README header, the README package-family table, and every
  packaged component README, so the README shown on each package's NuGet page links to that package (#855).
* Added branch tests for the 26 classes below 80% branch coverage in the published coverage report. Every class is now
  at or above 80%; overall branch coverage rises from 87.6% to 92.3% and line coverage from 97.4% to 98.4%. The change
  is test-only and modifies no library code (#862).

### Changed

* Aligned the documentation homepage with the organization
  [landing-page standard](https://github.com/AsiBackbone/.github/blob/main/LANDING-PAGE-STANDARD.md) v1.0.0. A
  problem-first hero states what the framework solves and when to evaluate it and keeps the not-an-intelligence-engine
  and host-responsibility boundary; six Start here cards cover fit, the 15-minute quick start, adoption, runtime
  decisions, hardening, and the API reference; an Is AsiBackbone a fit? callout routes to Adoption and Target Use Cases;
  and Related projects and Design philosophy close the page. Detailed package, release, maintainer, and historical
  content is unchanged below the first-contact sections. The navbar AsiBackbone menu exposes Organization, Learning,
  Community, Framework, Template, and GitHub, replacing Resources and the redundant Overview item; the footer adds source,
  community, license, and archive links; and every page now has a skip link. `scripts/Validate-LandingPage.ps1` checks
  the homepage, navigation, and footer in CI (AsiBackbone/.github#17).
* Every DocFX build in CI, documentation and quality-report publishing, package publishing, and release validation now
  runs with `--warningsAsErrors`, so a DocFX warning fails the workflow instead of publishing a site with warnings. The
  new `scripts/Validate-DocFxStrictBuild.ps1` runs in CI and fails if any workflow DocFX build drops the flag or if one
  of those five workflows stops building DocFX, and contributor and release documentation use the same strict command
  (AsiBackbone/.github#20). Package contents and runtime behavior are unchanged.
* Removed the `styles/**` and `examples/**` DocFX resource globs, which pointed at directories that do not exist, and
  replaced the legacy name "ASI Backbone Learning" with "AsiBackbone Learning" in the README, contributor guidance,
  API reference, documentation articles, and cross-repository link manifest. The 3.2.3 release notes keep the name
  they were published with (#868).
* Restored concise product-fit and simpler-design guidance near the README's practical-problem introduction, and
  exposed the existing Adoption and Target Use Cases page from the documentation task picker and Get Started
  navigation (#860).
* Routed package support questions to the
  [AsiBackbone organization Discussions](https://github.com/orgs/AsiBackbone/discussions) in the support policy and the
  issue-form contact link, and asked project-specific posts to name the repository and package version (#861).
* Added the top-level `doi` field for the Zenodo concept DOI to `CITATION.cff`, alongside the existing DOI identifier
  (#857).

### Fixed

* Corrected the `IAcknowledgmentChallengeService` source link in the AI agent gateway scenario, which still pointed at
  the former `Handshakes` folder instead of `src/AsiBackbone.AspNetCore/Acknowledgments/`. The new documentation link
  validation found it (#867).
* Fixed the published-HTML metadata script inserting a literal `\n` instead of a line break before `</head>` when the
  document's line endings differ from the platform's (LF DocFX output processed on Windows). Browsers treated that text
  as body content, so the injected description meta tags moved into `<body>` and `\n` appeared at the top of the page in
  local Windows builds; published Linux builds were unaffected. The script now matches the document's own line endings,
  and its self-test covers LF and CRLF documents and rejects any literal `\n`. The script is again identical to the
  copies in Learning and NetCoreApplicationTemplate.
* Ensured every published documentation page has page-specific search and social-preview descriptions when authored metadata is absent, and marked generated coverage and mutation reports `noindex` so search engines focus on durable documentation.
* Publish Documentation no longer drops a deployed mutation report when fetching it from GitHub Pages fails
  transiently. Each report's `index.html` is fetched directly, non-404 failures are retried with backoff, and only an
  HTTP 404 is treated as a report that was never published (#863).

### Security

* Pinned the transitive `System.Security.Cryptography.Pkcs` dependency, which `Microsoft.Data.SqlClient` resolved to
  9.0.11, to the patched 10.0.13 release for the .NET denial-of-service advisories CVE-2026-70162
  ([GHSA-2fmv-rv2c-59x7](https://github.com/advisories/GHSA-2fmv-rv2c-59x7)) and CVE-2026-84008
  ([GHSA-846f-f764-76mx](https://github.com/advisories/GHSA-846f-f764-76mx)). The pin is an explicit reference in
  `AsiBackbone.EntityFrameworkCore.Tests`, the only project whose restore graph includes `Microsoft.Data.SqlClient`, so
  repository builds no longer fail NuGet audit. No shipped package or `AsiBackbone.Templates` scaffold depends on
  `Microsoft.Data.SqlClient`, so package consumers are unaffected and need no action (#870).

### Compatibility

* `7.1.1` is a backward-compatible patch release for the stable `7.x` package family. Apart from version metadata,
  package contents change only in their README files; public APIs, runtime behavior, package dependencies, schemas,
  and canonical wire values are unchanged from `7.1.0`.
* Package IDs and the `net10.0` target remain unchanged. `AssemblyVersion` remains `7.0.0.0`; package and file versions
  advance to `7.1.1` and `7.1.1.0` respectively.

## [7.1.0] - 2026-10-03

### Added

* Analyzer rule `ASIB004` warns when a `SigningRequest`, `SignatureVerificationRequest`, or `ManagedKeySignRequest`
  is created without setting `SignatureInput`. Such a request silently falls back to the pre-6.0 hash-only signature
  input, so the fallback bypassed the `ASIB902` deprecation warning and produced signatures that fail default
  version 1 verification. `GovernanceArtifactSigner` and `GovernanceArtifactVerifier` already set the input.

### Changed

* Marked `GovernanceSignatureInput.CreateLegacy(...)`, which produces the pre-6.0 hash-only signature input, obsolete
  with warning diagnostic `ASIB902`. Current signing and verification should use the version 1 signature input from
  `CreateV1(...)`. `CreateLegacy` remains available in the `7.x` line, and removal is deferred to the next permitted
  major version (`8.0`). See the [ASIB902 migration guide](docs/articles/asib902-legacy-signature-input.md).
  `VerificationPolicyContext.WithLegacySignatureInputAllowed()` is **not** deprecated: verifying artifacts signed
  before 6.0 remains a supported opt-in with no planned removal, so governance evidence stays verifiable for its
  retention period.
* Marked `GovernanceOutboxDrainWorkerOptions.RetryClock` obsolete with warning diagnostic `ASIB903`. A custom delegate
  bypasses the registered `TimeProvider` for the hosted drain cycle by supplying the explicit timestamp passed to
  `GovernanceOutboxDrain.DrainAsync(...)`; that timestamp is then used for retry-ready checks, claim timing, and persisted
  drain transitions. It can therefore disagree with other `TimeProvider` consumers, such as local-development signing.
  Register a `TimeProvider` instead. A custom delegate is still honored in the `7.x` line, and removal is deferred to
  `8.0`. See the
  [ASIB903 migration guide](docs/articles/asib903-outbox-retry-clock.md).
* Pinned every workflow job to `ubuntu-24.04` instead of `ubuntu-latest`, which GitHub migrates to Ubuntu 26 beginning
  October 19, 2026. Moving to a newer runner image is now an explicit, reviewable change.
* Project branch-status automation no longer fails issue-branch pushes when the issue is not yet in the project. The
  project App token is limited to organization Projects (#815), so it cannot add items to a project owned by a personal
  account; the workflow now reports that `Resource not accessible by integration` error as a `Project status not
  updated` warning instead. Any other failure to add the issue still fails the job. Project PR-status automation
  reports the same warning when a linked issue is not in the project, rather than skipping it silently. Removed the
  commented-out branch-name parser.
* The template package smoke test sets `DOTNET_ADD_GLOBAL_TOOLS_TO_PATH=false`, so its isolated `DOTNET_CLI_HOME` no
  longer adds a temporary `.dotnet/tools` directory to the Windows user `PATH` on every local run.
* Updated test, sample, and infrastructure dependencies: `FsCheck` 3.4.0, `coverlet.MTP` 10.1.0,
  `Npgsql.EntityFrameworkCore.PostgreSQL` 10.0.3, `SQLitePCLRaw.bundle_e_sqlite3` 3.0.5, and `Aspire.Hosting.AppHost`
  13.6.0. Shipped package dependencies are unchanged; `Microsoft.CodeAnalysis.*` stays at 5.6.0 so the analyzer's
  minimum consumer compiler version does not rise.
* Dependabot commit messages use the prefix `chore` with the dependency scope, producing `chore(deps): ...` instead of
  `chore(deps)(deps): ...`.

### Documentation

* Added the [ASIB901 migration guide](docs/articles/asib901-create-execution-boundary.md) for the legacy
  `CreateExecutionBoundary(...)` deprecation, which previously had only a section in Capability Grant Hardening, and
  pointed the `ASIB901` diagnostic link at it. Every `ASIB9xx` deprecation now has its own guide, as the deprecation
  policy requires.
* The analyzer README and Roslyn Analyzers article now add dedicated reference guidance for the previously released
  `ASIB003` rule and document the new `ASIB004`.

* The published documentation site now includes an XML sitemap at
  `https://asibackbone.github.io/AsiBackbone/sitemap.xml`, generated by DocFX on every build, so search engines
  can discover the conceptual and API reference pages.
* Added a [deprecation and major-release policy](docs/articles/api-compatibility-and-semver.md#deprecation-and-major-release-policy)
  for changes after `7.0.0`. Stable public APIs are removed or renamed only in a major release after an
  `[Obsolete]` warning with an `ASIB9xx` diagnostic and a shipped replacement, and a deprecation remains available
  for at least 90 days and one subsequent minor release. At most one major release is published in any rolling
  six-month period, each is announced at least 30 days before tagging, and the next major release will not be
  tagged before 2027-03-26. A documented security exception covers High and Critical vulnerabilities that cannot
  be fixed compatibly.
* `SUPPORT.md` and `SECURITY.md` now commit the preceding major line to High and Critical vulnerability fixes for six
  months after a new major release. `6.x` receives those fixes through 2027-03-26; it was previously best effort only.
  `GOVERNANCE.md` and the release cadence article link to the policy.
* The API compatibility article's promise heading and provider-package guidance now refer to the `7.x` line instead
  of the superseded `5.x` line.
* The API compatibility article's introduction and compatibility promise now describe `4.x`, `5.x`, and `6.x` as
  previous stable lines and `7.x` as the current line, instead of saying `5.0.0` starts the current stable line
  (#842).
* Historical pages no longer route current readers to version-specific release records. The alpha package boundary
  and Core alpha readiness review pointed current stable guidance at the `1.2.1` release notes, and the historical
  stable API review pointed current package status at the `3.0.0` release notes. They now link to Releases &
  Compatibility and the API compatibility article, and keep the older release links as labeled history. The
  post-`2.0.0` documentation currency review now carries a historical banner and describes its `2.0.x` posture as of
  the review (#842).
* Documentation release-claim validation now checks current-reader pointers in the historical pages listed in the new
  `historicalPointerPaths` setting. A pointer that links current readers to a version-specific release record fails
  validation, while historical facts in those pages remain unchecked (#842).

### Compatibility

* `7.1.0` is a backward-compatible minor release for the stable `7.x` package family. It adds analyzer guidance and
  begins documented deprecation windows without removing the retained APIs or changing their runtime behavior.
* Package IDs and the `net10.0` target remain unchanged. `AssemblyVersion` remains `7.0.0.0`; package and file versions
  advance to `7.1.0` and `7.1.0.0` respectively.

## [7.0.0] - 2026-09-26

### Added

* The NCAT audit-completion adapter sample now validates NCAT completion messages against NCAT's versioned,
  pinned [audit-completion contract vectors](docs/articles/ncat-audit-completion-adapter.md#ncat-contract-vectors).
  `NcatAuditCompletionContract` checks schema versions, the digest algorithm and format, the persistence outcome,
  idempotency key derivation, and canonical manifest evidence before a message becomes an adapter handoff.
  `NcatContractVectorTests` replays every valid vector, invalid message, and no-message outcome from the vendored
  NCAT fixture. The weekly `NCAT Contract Vectors` workflow reports when NCAT advances the contract past the pin.
  Neither repository references the other at compile time, and no packaged product changes (#826).

### Changed

* Updated the repository-pinned DocFX tool from 2.78.5 to 2.81.0.
* Refactored `CapabilityGrantValidator.ValidateMetadata` into explicit ordered guard clauses while preserving the
  existing first-failure precedence, validation categories, policy actions, failure codes, messages, and success
  behavior. Focused tests now lock precedence when multiple metadata fields are invalid (#827).
* Marked the retained `CapabilityGrantValidationOptions.CreateExecutionBoundary(...)` factory obsolete with the
  warning diagnostic `ASIB901`. The method still exists and still fails closed at runtime for binary compatibility,
  but new source now receives a compiler/IDE warning directing callers to
  `CreateBoundExecutionBoundary(CapabilityGrantBindingExpectations, ...)`. The warning is intentionally not an error
  in the `7.x` line; removal is deferred to the next permitted major version (`8.0`) (#825).

### Documentation

* Corrected [Outbox Multi-Worker Concurrency Guidance](docs/articles/outbox-multi-worker-concurrency.md) so the
  `GovernanceOutboxDrain` path, EF Core migration guidance, deployment recommendations, and wording boundary all
  reflect the current `GovernanceOutboxOptions.UseClaimLeases = true` default. The non-claiming candidate path is now
  documented as an explicit opt-out that can permit duplicate provider emission in multi-worker deployments, and the
  article links the runtime default to its existing core unit-test assertion (#824).
* Expanded [Canonical JSON v1 Format](docs/articles/canonical-json-v1.md) into the normative specification for
  `asibackbone.canonical-json.v1`. It now covers envelope descriptor trimming, property ordering, the full string
  escaping table, integer handling, an exact double formatting algorithm with a locked table of boundary values, array order and string-set normalization, timestamp formatting,
  enumeration wire strings, and metadata filtering and normalization. It records as a contract decision that
  leading and trailing white space in allow-listed metadata keys and values is insignificant and that runtime null,
  empty, and white-space-only metadata values are equivalent. No canonical bytes change, so the version stays
  `asibackbone.canonical-json.v1`. Three further golden vectors, covering escaping and integers, decision receipt builder normalization, and a
  governed operation execution receipt, are published with SHA-256 values and locked by
  `CanonicalJsonV1InteroperabilityTests`. `GovernedOperationExecutionReceiptCanonicalPayload` now uses the same metadata filter as `CanonicalPayloadBuilder`;
  `DecisionReceipt.Create` and `GovernedOperationExecutionReceipt.Create` reject metadata keys that collide after
  trimming so no value can be discarded before canonical filtering. Existing non-colliding receipt canonical bytes
  are unchanged, and a fourth vector locks the governed-operation output. Signing, verification, managed-key, and
  signed-record documentation and
  the `AsiBackbone.Signing.ManagedKey` package README now link to the specification (#814).

### Fixed

* `EfCoreGovernanceOutboxStore` claim acquisition now restates claim eligibility on the rows the set-based claim
  update writes, not only in the candidate subquery that chooses them. Under SQL Server and PostgreSQL row locking,
  a worker whose claim waited on another worker's row locks could otherwise resume with candidates it chose before
  the other claim was visible, overwrite that worker's claim token, and leave two workers holding the same entry.
  The waiting worker now skips rows claimed while it waited and may receive a smaller or empty batch. The change is
  provider-neutral LINQ and adds no provider-specific SQL. New opt-in contention tests exercise SQL Server with
  `READ_COMMITTED_SNAPSHOT` off and on, and PostgreSQL, covering pending, retry-ready, and expired-lease claims plus
  unscripted multi-worker contention. They are skipped unless `ASIBACKBONE_TEST_SQLSERVER_CONNECTION` or
  `ASIBACKBONE_TEST_POSTGRES_CONNECTION` is set, and the new `EF Core provider contention` CI job runs them against
  service containers with `ASIBACKBONE_TEST_PROVIDERS_REQUIRED=true` so they cannot pass by skipping. The multi-worker
  concurrency guidance now records the claim guarantee for each provider and names the tests that evidence it; other
  relational providers are listed as unverified (#823).

### Security

* Replaced the long-lived `PROJECT_TOKEN` PAT used by project-status automation
  with SHA-pinned `actions/create-github-app-token` installation tokens. The
  project App is limited to organization Projects write plus repository Issues
  and, where required, Pull requests read. Dependabot and fork pull requests do
  not mint the credential, and maintainer guidance now documents App setup,
  private-key rotation, PAT retirement, and behavioral validation (#815).
* Acknowledgment challenge binding now fails closed for unknown, unauthenticated, `Unknown`-typed, or shared
  `"unknown"` actors. Direct challenge creation rejects an insufficient actor binding, response handling returns the
  stable `acknowledgment.challenge.actor_unbound` failure code, and endpoint governance returns a coded `403` without
  issuing a challenge. Hosts that intentionally establish a distinct binding must supply a known, authenticated actor
  context through their actor resolver (#811).
* Fixed canonical signed payload reconstruction across the 6.x to 7.0 rename boundary. Canonical v1 now maps every
  enum-derived signed field through explicit protocol constants instead of CLR `Enum.ToString()`: governance actor type,
  decision and constraint outcomes, decision-receipt lifecycle stage, governance emission event type, emission/outbox
  status, and governed-operation persistence outcome. In particular, `GovernanceEmissionEventType.DecisionReceipt`
  (`500`) retains the 6.0 canonical wire value `"AuditResidue"`, so retained 6.0 governance-emission payloads and hashes
  reconstruct and verify under 7.0 without re-signing. Golden vectors lock every affected value family (#813).
* **Breaking (behavior):** `CapabilityGrantValidator` now compares the signed grant's `SubjectId` and `OperationName` with normalized host
  expectations. Mismatches fail closed with the new `SubjectMismatch`/`capability.subject-mismatch` and
  `OperationMismatch`/`capability.operation-mismatch` results. `CreateBoundExecutionBoundary` requires
  `CapabilityGrantBindingExpectations` that populate `ExpectedSubjectId`, preventing consequential execution from
  accidentally omitting the current-subject binding. The
  retained `CreateExecutionBoundary` method throws rather than constructing an unbound profile, preserving its source and binary
  signature while failing closed. `Create` and `CreateMetadataValidation` can opt into either expectation through
  `WithExpectedBindings`; omitting them remains explicit for reduced validation paths. Callers must pass the authenticated
  current subject and should pass the requested operation when the grant is operation-bound (#810).
* Added `GovernanceArtifactVerifier.VerifyTypedAsync`, which rebuilds the canonical payload from
  `SignedGovernanceArtifact<TArtifact>.Artifact` through a caller-supplied `Func<TArtifact, CanonicalPayload>` and compares
  the rebuilt hash with the signed canonical hash before invoking the verification provider. A typed artifact paired with
  an authentic but different retained payload/hash/signature now fails closed as `signature.typed-artifact-mismatch` in
  the `HashMismatch` category. The existing `VerifyAsync` and `SignedGovernanceArtifacts.Rehydrate` paths remain explicit
  payload-only structural checks for compatibility; their documentation now states that they do not authenticate the
  separately supplied typed object. Hosts that consume `Artifact` after verification should use `VerifyTypedAsync` with
  the matching first-party `CanonicalPayloadBuilder` and the same payload options used when signing (#809).

### Documentation

* Corrected pre-release wording for `7.0.0`. Evergreen documentation no longer calls the unpublished `7.0.0` the current
  release; it describes `7.0.0` as the prepared next release on `main` and `6.0.0` as the latest published stable
  release. `eng/documentation-release-claims.json` now declares a `publication` state (`prepared` or `released`) and
  the latest published version. The documentation release-claim validator rejects prepared-version "current release"
  claims while prepared, rejects leftover prepared or older latest-published wording once released, and accepts a new
  `-ReleaseTag` parameter that uses the repository's release-tag grammar: stable tags require the `released` state and
  prerelease tags such as `v7.0.0-rc.1` require the `prepared` state. The Version Consistency, Stable Release
  Validation, and package-publishing workflows pass the tag on tag refs; package publication now requires a tag ref, so
  branch dispatches are pack-only. The release process switches the state in the release-preparation pull request
  (#812).

### Release summary

`7.0.0` is a major release for the AsiBackbone package family. It strengthens
acknowledgment actor binding, capability-grant execution binding, typed-artifact
verification, and DLP fail-safe defaults. Two of those corrections change
stable contracts: response-actor binding and the DLP enum value changes. The
release also completes the 6.0 naming work by renaming the compatibility names
that 6.0 retained, and renames five Entity Framework Core columns to match.

The first contract-changing correction binds acknowledgment responses to the
actor the challenge was issued to. The second moves the DLP classification enums
off their permissive zero values, which changes the numeric value of every
existing member of `DlpFailureBehavior` and `DlpIntentRiskLevel`. Under the repository's
[API compatibility and SemVer contract](docs/articles/api-compatibility-and-semver.md),
an enum value change affects a stable package contract and cannot ship on the
`6.x` line, where `AssemblyVersion` stays pinned at `6.0.0.0` and a consumer
would otherwise load a library that reinterprets its inlined constants without
any change in assembly identity.

The `AuditResidue*`, `LiabilityHandshake*`, `Handshake*`, and `CapabilityToken*`
names that 6.0 kept for compatibility are renamed to the decision receipt,
acknowledgment, and capability grant vocabulary, and the `Handshakes` and
`CapabilityTokens` namespaces become `Acknowledgments` and `CapabilityGrants`.
No `[Obsolete]` forwarding aliases are provided. Signed and telemetry contracts
keep their 6.x values: canonical artifact tags, signed payload bytes,
OpenTelemetry event and attribute names, EF Core table names, reason codes,
diagnostic IDs, and the `AddAsiBackbone*` registration methods are unchanged.
JSON produced by serializing the renamed types uses the new property names, so
`auditResidueId` becomes `decisionReceiptId`.

Package IDs and the `net10.0` target remain unchanged. `AssemblyVersion`
advances to `7.0.0.0`; package and file versions advance to `7.0.0` and
`7.0.0.0` respectively.

Consumers moving from `6.x` must follow the
[6.x to 7.0 migration guide](docs/articles/upgrade-600-to-700.md). Hosts that
use `AsiBackbone.EntityFrameworkCore` must add and review a database migration,
and hosts that store or parse decision receipt JSON must update for the new key.

### Security

* **Breaking (behavior):** `IAcknowledgmentChallengeService.HandleResponse` now binds the acknowledgment response to the
  challenged actor. The `actor` argument must match the `ActorId` and `ActorType` recorded by `CreateChallenge`, otherwise
  the response fails with the new `acknowledgment.challenge.actor_mismatch` reason code and no
  `AcknowledgmentResponse` is produced. Previously the response was validated only against the handshake
  identifier and the required acknowledgment code, so any actor that could name an active challenge could satisfy it and
  the resulting acknowledgment attributed the liability to whoever answered rather than to whoever was challenged. Hosts
  that resolve the current actor per request must resolve the same principal on both legs of the round trip. This does not
  add challenge expiry or single-use enforcement, which remain host responsibilities.
* **Breaking (binary and persisted values):** `DlpFailureBehavior` and `DlpIntentRiskLevel` each gained an `Unspecified`
  member at zero, shifting every other member up by one. Previously `DlpFailureBehavior.Allow` and
  `DlpIntentRiskLevel.Low` were the default values, so an unset property, an absent configuration value, a deserialized
  payload that omitted the field, or a database column default resolved a screening failure to the most permissive
  outcome. Supplying `Unspecified` now raises `ArgumentOutOfRangeException` rather than being defaulted:
  `DlpFailurePolicyContext.Create` rejects an unassigned risk level, `DlpFailurePolicyOptions.GetBehavior` rejects an
  unconfigured tier behavior or override, and `DlpFailurePolicyResolution.Create` rejects an unresolved behavior. Source
  that refers to these members by name is unaffected; consumers that persisted or transmitted the numeric values must
  remap them, because enum constants compiled against `6.0.0` retain the previous numbers.

### Changed

* Advanced the package family to the `7.x` major line. `AssemblyVersion` and `FileVersion` move to `7.0.0.0`, and
  `VersionPrefix` moves to `7.0.0`. The package validation baseline stays at `5.1.0`, so the intentional breaks in this
  release are recorded as exact suppressions in the package compatibility suppression files rather than by disabling
  validation.
* **Breaking (source and binary):** Renamed the compatibility names that 6.0 retained. The namespaces
  `AsiBackbone.Core.Handshakes`, `AsiBackbone.AspNetCore.Handshakes`, `AsiBackbone.Core.CapabilityTokens`, and
  `AsiBackbone.Storage.InMemory.CapabilityTokens` become `.Acknowledgments` and `.CapabilityGrants`.
  `LiabilityHandshakeRequest`, `LiabilityHandshakeAcknowledgment`, and `LiabilityHandshakeRiskLevel` become
  `AcknowledgmentRequest`, `AcknowledgmentResponse`, and `AcknowledgmentRiskLevel`; `RequireLiabilityHandshakeAttribute`
  and `IEndpointLiabilityHandshakeMetadata` become `RequireAcknowledgmentAttribute` and `IEndpointAcknowledgmentMetadata`;
  `CapabilityTokenGrant` and `CapabilityTokenValidationCategory` become `CapabilityGrant` and
  `CapabilityGrantValidationCategory`; and the `Handshake*Entity` persistence types become `AcknowledgmentRequest*Entity`
  and `AcknowledgmentResponse*Entity`. Members and constants named `AuditResidue*`, including `AuditResidueId`,
  `WithAuditResidueId`, `FindByAuditResidueIdAsync`, `CanonicalArtifactTypes.AuditResidue`,
  `GovernanceEmissionEventType.AuditResidue`, and `AuditResidueCreatedEventName`, become `DecisionReceipt*`. The 6.0
  naming record planned these for deprecation in `6.x` and removal at the next major version; they are renamed directly
  with no forwarding aliases. `GovernanceEmissionEventType.DecisionReceipt` keeps the numeric value `500`. The complete
  inventory is in the [6.x to 7.0 migration guide](docs/articles/upgrade-600-to-700.md#legacy-compatibility-names-are-renamed).
* **Breaking (persisted schema):** Renamed five Entity Framework Core columns to match the renamed properties:
  `AuditResidueId` becomes `DecisionReceiptId` in `AsiBackboneAuditLedgerRecords` and
  `AsiBackboneAuditResidueLifecycleEvents`, `EnvelopeAuditResidueId` becomes `EnvelopeDecisionReceiptId` in
  `AsiBackboneGovernanceOutboxEntries`, `HandshakeRequestId` becomes `AcknowledgmentRequestId` in
  `AsiBackboneHandshakeRequestMetadata`, and `HandshakeAcknowledgmentId` becomes `AcknowledgmentResponseId` in
  `AsiBackboneHandshakeAcknowledgmentMetadata`. The dependent indexes and foreign keys are renamed with them; table names
  are unchanged. Hosts must add a migration and confirm it renames these columns rather than dropping and re-adding them,
  which would delete existing data. The
  [reference migration](docs/articles/upgrade-600-to-700.md#ef-core-schema-changes-migration-required) lists every
  operation.
* **Breaking (serialized):** JSON produced by serializing `DecisionReceipt`, `AuditLedgerRecord`, or
  `GovernanceEmissionEnvelope` with `System.Text.Json` now uses `decisionReceiptId` where 6.x used `auditResidueId`
  (`DecisionReceiptId` and `AuditResidueId` with default serializer options), because the property is renamed.
  Canonical signed payloads use explicit key names and are unaffected. Stored 6.x JSON deserialized into a 7.0 type
  leaves `DecisionReceiptId` `null`, because unrecognized members are ignored by default, so consumers must migrate or
  translate stored documents and update queries that read the old key. See the
  [migration guide](docs/articles/upgrade-600-to-700.md#decision-receipt-json-uses-decisionreceiptid).
* **Breaking (binary):** `GovernanceOutboxDrain` and `GovernanceOutboxDrainHostedService` each take an optional trailing
  `TimeProvider? timeProvider = null` constructor parameter. Source that constructs them is unaffected; assemblies
  compiled against `6.0.0` must be rebuilt, which `7.0.0` already requires. Each type keeps a single constructor so
  dependency injection still names the exact missing service, such as `IGovernanceOutboxStore`, when a drain
  dependency is unregistered.
* **Breaking (behavior):** `UseLocalDevelopmentSigning` and `LocalDevelopmentSigningService` now hold a snapshot of the
  supplied `LocalDevelopmentSigningOptions` instead of the caller's instance. Every option has a public setter, so an
  assignment made after registration, including setting `AllowInProduction` after the production guard had run, could
  previously change what the registered provider did. The options resolved from the container are now a copy.

### Added

* Services now read time from `TimeProvider`. `GovernanceOutboxDrain`, `GovernanceOutboxDrainHostedService`, and
  `LocalDevelopmentSigningService` take a `TimeProvider`, and dependency injection supplies a registered one, falling
  back to `TimeProvider.System`. The local-development signer previously stamped `SignedUtc` from an unoverridable
  `DateTimeOffset.UtcNow`. `GovernanceOutboxDrainWorkerOptions.RetryClock` remains supported: while it keeps its default
  the worker reads the registered `TimeProvider`, and an assigned delegate still takes precedence. Core static factories
  such as `DecisionReceipt.FromDecision` already accept explicit timestamps and keep their `DateTimeOffset.UtcNow`
  fallback when none is supplied.
* `AcknowledgmentChallengeResult.CanProceed` is `true` only when the response was handled and the actor accepted.
  `Succeeded` is also `true` for a handled refusal, because a refusal is recorded as an acknowledgment, so a host that
  gated the operation on `Succeeded` proceeded after an explicit decline. `CanProceed` matches
  `GovernanceDecision.CanProceed` and is the check to gate on.

### Fixed

* `EfCoreGovernanceOutboxStore` claim transitions silently did nothing when the entry had been enqueued through the same
  `DbContext`. The set-based claim update bypasses the change tracker, so the instance `EnqueueAsync` left tracked kept
  its pre-claim values and identity resolution returned it to later queries. `MarkClaimDeliveredAsync` therefore
  returned the entry still `Pending` without recording delivery, letting another worker re-claim and re-emit it after
  the lease expired, and `ReleaseClaimAsync` left the claim held. The store now reconciles tracked instances of rows it
  has just claimed: an unchanged instance is detached so the next query reloads it, while a modified or deleted instance
  keeps its unsaved host changes except for the claim-governed columns, the columns the claim wrote plus `Status`.
  Those are resolved from the persisted claimed row, so a pending host status or claim-field change cannot make the
  tracked instance look terminal or unclaimed and short-circuit the transition.
* `LocalDevelopmentSigningService` creates its key with `RSA.Create(int)` instead of assigning `KeySize` after
  creation, whose behavior varies by platform provider. A key size that passes option validation but that the provider
  cannot generate, such as `2049`, now raises `InvalidOperationException` with the other configuration failures instead
  of an unexpected `CryptographicException`, and a generated key of a different size is refused rather than used.

## [6.0.0] - 2026-09-19

### Release summary

`6.0.0` is a major release for the AsiBackbone package family. It adopts
plain-language semantic names across the public API, removes members whose
`5.x` deprecation windows completed, and corrects security-sensitive signature
verification and capability-grant behavior.

Package IDs, public namespaces, and the `net10.0` target remain unchanged.
`AssemblyVersion` advances to `6.0.0.0`; package and file versions advance to
`6.0.0` and `6.0.0.0` respectively.

Consumers moving from `5.x` must follow the
[5.x to 6.0 migration guide](docs/articles/upgrade-500-to-600.md).

### Changed

* **Breaking (source and binary):** Renamed public types and helper members to
  plain-language semantic names, including decision receipts, governance
  constraints, policy evaluators, result types, endpoint governance, outbox,
  persistence, and testing APIs. The complete inventory is recorded in the
  [6.0 public API naming convention](docs/articles/public-api-naming-600.md).
  Decision-receipt helper parameters now use `receipt`; the request-correlation
  extension container and decision-receipt sink contract members use the same
  vocabulary.
* **Breaking (source and binary):** Renamed
  `RequireGovernancePolicyAttribute` to `GovernancePolicyAttribute` to reflect
  that the attribute marks policy metadata but does not itself enforce policy.
* Updated the Entity Framework Core and Microsoft Extensions packages to
  `10.0.12`, Microsoft.NET.Test.Sdk to `18.10.0`, dotnet-stryker to `5.0.0`,
  and pinned GitHub Actions to their current reviewed revisions.

### Removed

* **Breaking (source and binary):** Removed the five partial-argument policy
  evaluator constructors deprecated under `ASIB900` in `5.2.0`. Use
  `DefaultGovernancePolicyEvaluator.CreateBuilder<TContext>()` or the
  all-dependencies constructor.
* **Breaking (source and binary):** Removed the obsolete
  `RequireGovernancePolicy` route-builder extensions. Use
  `MarkGovernancePolicy`.

### Security

* **Breaking (behavior):** Signature-verification pin mismatches now deny by default instead of deferring or
  escalating, extending the 5.0 key-pin correction to the remaining pins. A `RequiredProvider` mismatch previously
  reported `ProviderUnavailable` (`signature.provider-unavailable`, default `Defer`), so an artifact signed by the wrong
  provider was treated as a transient outage. An `ExpectedPolicyVersion` or `ExpectedPolicyHash` mismatch previously
  reported `CanonicalizationMismatch` (default `Escalate`). Both now report the new
  `SignatureVerificationCategory.UntrustedSigningContext` with `signature.provider-not-trusted` or
  `signature.policy-context-not-trusted`, defaulting to `Deny`.
* **Breaking (behavior):** `CanonicalizationMismatch` and `MissingSignature` now default to `Deny`. Signing metadata
  describing a different artifact, or an artifact carrying no signature, is not evidence for the artifact presented.
  Hosts can opt a lower-assurance path back into `RequireAcknowledgment` for `MissingSignature` through
  `VerificationPolicyOptions.Create`.
* Capability-grant proof validation reports provider and policy-context pin mismatches, and provider-reported
  canonicalization mismatches, as `InvalidProof` with `Deny`.
* Added a test that pins the complete default verification action map, so a future category cannot silently inherit a
  soft default. See [Verification policy defaults](docs/articles/upgrade-500-to-600.md#verification-policy-defaults).
* **Breaking (wire format):** Signing providers now sign, and verification providers verify, a versioned signature
  input instead of the canonical hash text. `GovernanceSignatureInput.CreateV1` binds the format identifier, canonical
  descriptors, hash algorithm, hash value, and the `policy_version` and `policy_hash` signing metadata. Previously
  every `SigningMetadata` value was an unauthenticated label, so a validly signed artifact could be relabeled with a
  different policy context and still verify, and policy pins checked values the signature did not cover. Added
  `SigningRequest.SignatureInput`, `SignatureVerificationRequest.SignatureInput`, and
  `ManagedKeySignRequest.SignatureInput`; `SigningRequest.UsesLegacySignatureInput` and
  `SignatureVerificationRequest.UsesLegacySignatureInput` identify requests using the hash-only fallback. Host
  managed-key clients and verification services must sign and verify the supplied signature-input bytes.
* Artifacts signed before 6.0 fail version 1 verification. `VerificationPolicyContext.WithLegacySignatureInputAllowed()`
  opts a review path into a single hash-only retry; a signature accepted that way cannot satisfy a policy pin and
  denies with `signature.policy-context-not-authenticated`.
* The local-development verifier rejects provider labels other than its own with
  `localdev.signature.provider-not-trusted`, because the provider label is not part of the signature input.
  See [Signature input](docs/articles/upgrade-500-to-600.md#signature-input).
* `InMemoryCapabilityGrantUseStore` no longer permits replay of expired grants when a validator's `AllowedClockSkew`
  exceeds the store's `EvictionGracePeriod`. Previously the store evicted a grant's use record while the grant still
  validated within the skew, so the next use started a fresh count. A grant past the retention horizon, measured from
  the latest observed use time, is now refused with `capability.use-retention-elapsed`
  (new `CapabilityGrantUseResult.RetentionElapsed`). `EvictionGracePeriod` rejects negative values.
* Added issuer-scoped `StopGrant(issuer, grantId)` and `CancelGrant(issuer, grantId)` to `InMemoryCapabilityGrantUseStore`.
  Stop and cancel state was keyed by token ID alone while use counts were keyed by issuer and token ID, so stopping one
  issuer's grant stopped every issuer's grant sharing the identifier. The identifier-only overloads keep that
  all-issuer behavior and now document it.
  See [In-memory capability grant use store](docs/articles/upgrade-500-to-600.md#in-memory-capability-grant-use-store).

## [5.2.0] - 2026-09-14

### Release summary

`5.2.0` is a backward-compatible minor release for the stable `5.x`
AsiBackbone package family. It adds an additive policy-evaluator builder API,
starts the documented `ASIB900` deprecation window for five partial evaluator
constructors, and strengthens package compatibility, durable release evidence,
quality gates, documentation, and project stewardship.

Package IDs, public namespaces, and the `net10.0` target remain unchanged.
`AssemblyVersion` remains `5.0.0.0`; package and file versions advance to
`5.2.0` and `5.2.0.0` respectively.

### Added

* Added an opt-in adopter registry and structured self-report form, plus a
  cross-repository learn → try → adopt entry point.
* Defined evidence-based contributor → triager → Core Maintainer criteria,
  nomination, onboarding, review, and role-removal expectations.
* Added durable GitHub release publication for package SBOMs, package/hash
  mappings, exact release notes, and a release-evidence manifest, with a
  fail-closed post-upload asset check.
* Added a dated NuGet package-signing decision record with accepted residual
  risk, compensating controls, a mandatory review boundary, and event-driven
  re-evaluation criteria.
* Added `DefaultAsiBackbonePolicyEvaluator.CreateBuilder<TContext>()` and
  `AsiBackbonePolicyEvaluatorBuilder<TContext>` for fluent evaluator
  configuration of constraints, threat model contributors, decision policy,
  options, and logger.

### Deprecated

* Marked the five partial-argument `DefaultAsiBackbonePolicyEvaluator<TContext>`
  constructor overloads obsolete with diagnostic `ASIB900`. They will be
  removed in 6.0. Use the builder, or the constructor that accepts all
  dependencies, which remains supported for dependency injection. **Upgrade
  note:** projects with `TreatWarningsAsErrors` that call the obsolete
  overloads fail to build with `ASIB900` until migrated or suppressed with
  `<NoWarn>$(NoWarn);ASIB900</NoWarn>`. Type-based DI registrations are not
  affected. See the
  [ASIB900 migration guide](docs/articles/asib900-policy-evaluator-constructors.md).

### Changed

* Enabled `TreatWarningsAsErrors` and `CodeAnalysisTreatWarningsAsErrors`
  repository-wide so compiler, analyzer, and code-style warnings fail the
  build. `CS1591` remains a warning outside XML documentation enforcement mode
  so inventory reporting continues to work.
* Calibrated `eng/xml-docs/cs1591-baseline.csv` ceilings from the provisional
  500 to the observed inventory counts: `AsiBackbone.Core` 92,
  `AsiBackbone.Analyzers` 8, and 0 for every other public package project, so
  new undocumented public members fail the inventory gate.
* Distinguished retention-limited GitHub Actions artifacts from durable public
  release evidence and documented subject-digest provenance verification.
* Backfilled the original `v5.0.0` and `v5.1.0` package SBOM evidence onto their
  GitHub releases without rebuilding either tag.

### Fixed

* Fixed `scripts/Validate-XmlDocumentation.ps1` so `-Mode Enforce` no longer
  fails when no projects are staged, Windows project paths match baseline
  entries, validation builds always recompile instead of reporting zero gaps
  from up-to-date output, and `CS1591` findings are counted once and only
  for the project being validated.

### Compatibility

* The policy-evaluator builder is additive; no stable public member is removed.
* The five partial evaluator constructors remain available in `5.2.0` with
  diagnostic `ASIB900`; their documented removal target is `6.0`.
* The all-dependencies evaluator constructor remains supported for dependency
  injection.
* Package validation continues to compare `5.2.0` against the published
  `5.1.0` baseline.
* Package IDs, public namespaces, the `net10.0` target, and `AssemblyVersion`
  `5.0.0.0` remain unchanged.
* NuGet package author signing remains intentionally deferred; Source Link,
  SBOMs, provenance, release assets, and repository signatures remain distinct
  trust signals.

## [5.1.0] - 2026-09-11

### Release summary

`5.1.0` is a backward-compatible stabilization release for the stable `5.x`
AsiBackbone package family. It makes the package compatibility promise and the
repository's release, security, documentation, and stewardship controls easier
to verify and operate without changing runtime APIs or behavior.

Package IDs, public namespaces, and the `net10.0` target remain unchanged.
`AssemblyVersion` remains `5.0.0.0`; package and file versions advance to
`5.1.0` and `5.1.0.0` respectively.

### Added

* Added committed public API baselines for every managed package in the stable
  `5.x` family, plus an automated validator that compares the generated DocFX
  surface with the baseline and checks package dependency boundaries.
* Added documented repository-host security controls and an idempotent
  PowerShell management script for auditing or applying the required main-branch
  ruleset, secret scanning, push protection, and related controls.
* Added security-advisory distribution tooling that audits global advisory and
  CVE-request state, supports explicit apply and retry operations, treats
  unexpected API responses as failures, and keeps preview mode non-mutating.
* Added a documented branch-retention policy, dry-run-first maintenance tooling,
  deterministic fixtures, and tests for identifying merged or superseded stale
  branches while protecting active release and automation branches.
* Added `SUPPORT.md` and `MAINTAINERS.md` so support routing, supported release
  lines, operational ownership, release authority, and succession expectations
  are visible from the repository root.

### Changed

* Release validation now blocks on the committed public API baseline and stable
  package-boundary checks.
* Repository security documentation now records the expected host-side controls,
  evidence collection path, and explicit limitations of repository-local CI.
* Documentation ownership and navigation now separate current product guidance,
  maintainer evidence, release records, and historical material more clearly.
* Documentation-link validation now covers cross-repository links and release
  continuity claims, with stale current-release wording rejected by automation.
* Stable-package and external-consumer smoke tests now use stricter package and
  cancellation-token handling, reducing warning noise without changing the
  consumer contract.
* GitHub Pages workflows now emit scanner-friendly output paths and use the
  current pinned deployment action.
* Citation metadata now retains the Zenodo concept DOI while excluding a stale
  version-specific DOI from evergreen release metadata.

### Fixed

* Fixed security-advisory distribution handling for missing advisory endpoints
  and PowerShell preview mode so `-WhatIf` reports intended CVE-request actions
  without issuing mutations.
* Fixed documentation and quality-report workflow annotations so findings point
  to repository-relative source paths.

### Compatibility

* No stable public API additions, removals, or signature changes are included.
* No runtime behavior, durable artifact shape, package ID, public namespace, or
  target-framework changes are included.
* The committed API baselines are generated from `v5.0.0`; they establish an
  automated guard for compatible future `5.x` work rather than a new API surface.
* NuGet package signing remains intentionally deferred. Source Link, SBOM,
  provenance, release tags, and published release evidence remain distinct trust
  signals for consumers.

## [5.0.0] - 2026-09-07

### Release summary

`5.0.0` starts the stable `5.x` AsiBackbone package family and advances the
binary assembly identity to `5.0.0.0`. Package IDs, public namespaces, and the
`net10.0` target remain unchanged.

This is a security release resolving twelve findings from the September 2026
cross-repository review, including one critical and one high. Every behavior
change makes a governance path fail closed where it previously returned a
permissive result, which is why the work takes a major-version boundary. See the
[5.0.0 Migration Guide](docs/articles/upgrade-400-to-500.md); hosts that persist
the affected enums as integers need a data migration.

### Security

* `GovernanceArtifactVerifier.VerifyAsync` now recomputes the canonical payload hash and denies the artifact when the payload does not hash to the signed canonical hash value. Verification previously compared two values the artifact carried about itself — `SigningMetadata.SigningHash` against `CanonicalHash.HashValue` — and forwarded that self-reported hash to the provider, so a signature was checked against a stored hash rather than against the artifact content. A caller that rehydrated a signed artifact from storage or a queue could present modified content beside an authentic hash and signature pair and receive a valid, allowed outcome. The check runs before the provider is called and fails closed with `signature.hash-mismatch`; an artifact whose hash algorithm the built-in hasher cannot recompute fails closed with `signature.hash-algorithm-unsupported`, because Core cannot bind content it cannot hash.

* `CapabilityGrantValidator.ValidateAsync` now rebuilds the canonical payload from the grant it is about to evaluate, compares that hash to the signed hash, and asserts that the signed artifact type is `CanonicalArtifactTypes.CapabilityTokenGrant` and that the signed artifact identifier is the grant's `TokenId`. The validator evaluates issuer, audience, scopes, expiry, and bindings against `SignedGovernanceArtifact<CapabilityTokenGrant>.Artifact`, so without these checks a proof covering a narrower grant — or a validly signed hash from a different artifact type — could be attached to an attacker-supplied grant. Failures deny with `capability.proof-content-mismatch`, `capability.proof-artifact-type-mismatch`, and `capability.proof-artifact-id-mismatch`.

* A canonical descriptor that is absent from signing metadata is no longer treated as a match. `artifact_id`, `artifact_type`, `canonicalization_version`, and `payload_schema_version` must now be present and equal to the artifact being verified. The shipped factories always write all four, so an artifact missing one did not come from a canonical signing path.

* `AuditIntegrityVerifier.Verify` seeded the expected previous link hash with an empty string regardless of `requireGenesis`, so genuine partial chains were rejected while a forged restart — links rewritten from sequence N onward to claim no predecessor, with recomputed link hashes — verified. `Verify` now takes `expectedPreviousLinkHash` and fails closed with `integrity.expected-previous-hash-required` when a non-genesis partial chain supplies no anchor, and rejects any post-genesis link claiming an empty previous hash with `integrity.previous-link-hash-missing`.

* Key-pin mismatch against `ExpectedKeyId` or `ExpectedKeyVersion` returned `signature.key-version-unknown` under `UnknownKeyVersion`, whose default action is `Escalate`, so a grant signed under the wrong key received a softer outcome than a bad signature. It now emits `signature.key-not-trusted` under the new `UntrustedKey` category, defaulting to `Deny`.

* `CapabilityGrantValidator` forces `Deny` for a missing signature when proof is required. A stripped signature previously mapped to `RequireAcknowledgment`, which a host treating that action as "proceed after a click" would follow on a grant carrying no proof at all.

* `CapabilityGrantValidator.ValidateAsync` denies with `capability.validation-options-required` when options are omitted. The omitted-options path previously built permissive defaults and returned `Valid` for any unexpired grant, making the simplest call the least safe one. `CapabilityGrantValidationOptions` additionally rejects requiring proof or a use check without an audience expectation.

* `VerificationPolicyOptions.Create` refuses to map a failure category to `Allow` unless `allowUnsafeAllowOverrides` is set, since that mapping makes a failed verification indistinguishable from a valid one.

* `ManagedKeySigningService` rejects a provider response whose key identifier, key version, or signature algorithm differs from the request, with `managedkey.signing.key-mismatch`, `key-version-mismatch`, or the new `algorithm-mismatch`. The returned values were previously copied into signing metadata unchecked, recording a substitution as though it had been requested. A key version is compared only when the request or configuration pinned one, so provider-side version resolution still works.

* `UseLocalDevelopmentSigning` throws when the environment is Production unless `LocalDevelopmentSigningOptions.AllowInProduction` is set. The provider's key is generated per process and never persisted, so its signatures stop verifying after a restart, and the analyzer only reports calls it can read inside an environment branch. Local-development request-validation failures now also honor `ReturnUnsignedOnFailure = false` by throwing rather than returning unsigned metadata.

* `GovernanceArtifactSigner.Sign*Async` takes `requireSignature`, defaulting to `true`, and throws when the provider returns no signature. A failure or no-signature result previously produced an artifact with `IsSigned` false and raised nothing, so a caller that asked to sign could carry on holding an unsigned artifact.

* Email claims are no longer in `AsiBackboneHttpActorContextOptions.DefaultActorIdClaimTypes` or `DefaultDisplayNameClaimTypes`. Actor identifiers and display names are persisted verbatim and indexed in durable audit rows, so the framework's own defaults placed personal data there while the security guidance told hosts to keep it out.

* `CanonicalPayloadBuilder` throws when metadata keys collide after trimming. `"k"` and `" k"` both normalized to `"k"` and the last enumerated value won, so the hashed payload depended on enumeration order and one key's value could displace another's inside the signed payload.

* The web API template's sample capability validator checked whether the endpoint's own declared scopes contained the scope the endpoint declared, which is always true, so every caller passed. It now requires an authenticated caller and compares the scopes the caller presented against the scopes the endpoint requires, denying by default. The template registers no authentication scheme, so the scaffold denies until its owner adds one. The audit-residue endpoint is no longer an unauthenticated open lookup; it carries its own `sample.audit.read` capability requirement and emits governance audit.

* `InMemoryCapabilityGrantUseStore` keys use records by issuer and token identifier rather than token identifier alone, so two issuers sharing an identifier no longer share one use budget, and evicts records for grants that expired longer ago than `EvictionGracePeriod` instead of retaining every identifier for the process lifetime.

* **Breaking:** `VerificationPolicyAction`, `SignatureVerificationCategory`, `GrantUseState`, and `AuditIntegrityVerificationCategory` now reserve zero as an `Unspecified` sentinel that is rejected wherever the value is consumed. `Allow`, `Valid`, `Accepted`, and `Valid` respectively moved off zero, so `default(T)` — and a persisted column that yields zero for unrecognized input — no longer means "allow", "valid", or "accepted". Hosts persisting these values as integers must migrate rows holding zero, and hosts compiled against `4.x` must rebuild, because enum constants are inlined at compile time.

* Added `ASIB003`, reporting local-development signing registered with no environment guard at all. `ASIB002` only reports a call the analyzer can see inside a production branch, so the unconditional registration that actually reaches production went unreported.

* **Host mitigation for released versions:** hosts on `4.0.0` and earlier that verify rehydrated artifacts should reconstruct the canonical payload with `CanonicalPayloadBuilder`, recompute the hash with `CanonicalPayloadHasher.ComputeHash`, and compare it to the stored signing hash before treating a verification outcome as authoritative, as the [regulated storage and signing verification checklist](docs/articles/regulated-storage-and-signing-verification-checklist.md) describes. Hosts verifying partial audit chains should supply the hash of the link preceding the range, and hosts needing to establish they hold a complete chain should compare against a retained tip hash.

### Added

* Added `SignedGovernanceArtifacts.Rehydrate`, which recomputes the canonical payload hash and rejects a stored payload and hash that disagree. `FromSigningMetadata` accepts the hash a caller supplies, which is correct immediately after signing but establishes nothing about a triple read back from storage or received over a wire.

* Added `CapabilityGrantValidationOptions.ProofPayloadOptions` so a host that signed grants with non-default canonical payload options can supply the same options when proof binding rebuilds the payload.

* Added `expectedTipLinkHash` and `expectedTipSequence` to `AuditIntegrityVerifier.Verify`, with an `AuditIntegrityVerificationCategory.TruncatedChain` result. Any prefix of a valid chain is internally consistent, so without a stated tip a caller cannot establish it holds the whole chain. `MissingAnchor` reports a partial chain supplied without the hash that anchors it. The XML documentation now states that link metadata is outside the link hash and is therefore not authenticated by chain verification.

* Added `SignatureVerificationCategory.UntrustedKey`, `LocalDevelopmentSigningOptions.AllowInProduction` and `EnvironmentName`, `InMemoryCapabilityGrantUseStore.EvictionGracePeriod`, and an issuer-scoped `InMemoryCapabilityGrantUseStore.GetUseCount(string, string)` overload.

* Added `CapabilityTokenGrant.MaxUseCount` and `AsiBackboneSchemaVersions.StableArtifactsV2`, so an issuer can bind the use limit it authorized into the signed payload. Validation uses the narrower of the bound limit and any limit the caller supplies, so a relying party can tighten but never widen what was issued. The field is opt-in: a grant recording `StableArtifactsV1` canonicalizes exactly as it did in `4.x`, so grants signed before this release keep verifying.

### Migration

* Update all `AsiBackbone.*` package references from `4.0.0` to `5.0.0` and rebuild applications against `AssemblyVersion` `5.0.0.0`.
* Migrate persisted enum columns holding zero for `VerificationPolicyAction`, `SignatureVerificationCategory`, `GrantUseState`, and `AuditIntegrityVerificationCategory`.
* Supply explicit `CapabilityGrantValidationOptions`, including an audience expectation wherever proof or bounded-use checking is required.
* Supply `expectedPreviousLinkHash` when verifying a partial audit chain, and an expected tip when completeness matters.
* Replace local-development signing on production configuration paths, or set `AllowInProduction` deliberately.
* Review the [5.0.0 Migration Guide](docs/articles/upgrade-400-to-500.md) before upgrading.

### Changed

* Replaced the four-field capability grant payloads in the proof trust pin, clock skew, validation profile, and in-memory use store tests with `CanonicalPayloadBuilder.ForCapabilityTokenGrant`. Those reference implementations hashed `audience`, `expiresUtc`, `issuer`, and `scopes` only, which the new content binding correctly rejects.

### Compatibility

* Verification and capability proof validation now fail closed in cases that previously returned a valid outcome. A host whose artifacts are produced and verified through the shipped factories is unaffected. A host that hand-builds canonical payloads, stores a hash that was not computed from the payload it retains, or relies on a hash algorithm the built-in hasher does not implement will see denials where it previously saw allowances; those denials indicate the signature was not bound to the content being evaluated.

## [4.0.0] - 2026-09-06

### Release summary

`4.0.0` starts the stable `4.x` AsiBackbone package family. It advances the
binary assembly identity to `4.0.0.0` and makes governance outbox claim leasing
the safe default. Package IDs, public namespaces, and the `net10.0` target
remain unchanged.

The major-version boundary is required because hosts supplying a custom outbox
store must now implement `IAsiBackboneGovernanceOutboxClaimStore` or explicitly
disable claim leasing. The release also adds bounded claim recovery, canonical
capability-grant payload construction, explicit signature failure categories,
endpoint metadata and correlation hardening, and EF Core persistence fixes.

### Added

* Added 4.0.0 release notes, migration guidance, consumer verification, and a release-readiness record.

* Added `CanonicalPayloadBuilder.ForCapabilityTokenGrant`, covering every field a `CapabilityTokenGrant` carries (#699). `CanonicalArtifactTypes.CapabilityTokenGrant` existed but had no builder, so every consumer invented its own payload. The repository's own reference implementations in the validator tests and the stable-package smoke script hashed four fields — `audience`, `expiresUtc`, `issuer`, and `scopes` — while `CapabilityGrantValidator` also enforced `NotBeforeUtc`, `PolicyVersion`, `PolicyHash`, `AcknowledgmentId`, `HandshakeId`, `GatewayBinding`, and `ResourceBinding`. `SubjectId`, `OperationName`, and `IssuedUtc` were included in the canonical payload but were not compared with host expectations by the 4.0 validator. Fields outside the payload are outside the proof, so a value changed after signing still validated. Scopes are normalized to a sorted, de-duplicated, ordinal set; grant metadata remains filtered through `CanonicalPayloadOptions.AllowsMetadataKey`, whose allow-list is empty by default, so metadata is unbound unless a host opts a key in. Both reference implementations now use the builder.

### Deprecated

* `RequireGovernancePolicy` on the endpoint route-builder extensions is obsolete in favor of `MarkGovernancePolicy` (#698). The framework never resolved the marked policy type or selected constraints from it, so the `Require` name overstated what the method did. The replacement records identical metadata; migrating is a rename with no behavior change. The generic `MarkGovernancePolicy<TPolicy>` overload constrains `TPolicy` to `IAsiBackboneDecisionPolicy<AsiBackboneConstraintEvaluationContext>` to point at the mechanism that actually varies behavior by policy; the `Type` overload remains unconstrained for plain marker types.

### Fixed

* The hosted governance outbox drain now validates its scoped drain dependencies during host startup and fails startup with a critical diagnostic when the outbox store or governance emitter cannot be resolved (#704). Missing registrations previously produced warning-only polling failures forever while the outbox remained undrained.
* `UseEfCoreAuditLedger<TDbContext>`, `UseEfCoreAuditLifecycle<TDbContext>`, and `UseEfCoreGovernanceOutbox<TDbContext>` now bind their stores to the context named at each call site instead of registering the open `DbContext` service (#702). All three registered `DbContext`, so the last call won for every store: a host calling `UseEfCoreAuditLedger<AuditDb>()` and then `UseEfCoreGovernanceOutbox<OutboxDb>()` got every store bound to `OutboxDb`, failing only at runtime when a store reached for a set that context does not have. The registrations also collided with any `DbContext` registration the host owned. No public type or signature changed; the stores still take a `DbContext` constructor parameter.

### Changed

* Promoted central package metadata from `3.2.3` to `4.0.0`, advanced `AssemblyVersion` to `4.0.0.0`, and aligned citation, Zenodo, template, lock-file, Source Link, and current-release documentation metadata.
* Endpoint governance metadata sanitization now runs after request-derived metadata is merged, and the sanitized result is treated as authoritative when the evaluation context is built (#701). Request-derived values such as the `email` segment of `/users/{email}` were previously merged in after sanitization and never inspected. Building the evaluation context re-merged raw request metadata underneath the sanitized dictionary, so a redacted value overrode the raw entry by key but a dropped key — absent from the sanitized dictionary, with nothing to override the raw entry — was silently restored, leaving the strongest non-terminal sanitization action with no effect. `AsiBackboneHttpRequestCorrelation.ToEvaluationContext` gained a `mergeRequestMetadata` parameter, defaulting to `true`, so callers holding already-merged metadata can opt out of the second merge.
* A request with no selected endpoint now reports the `aspnetcore.endpoint.governance.unresolved_endpoint` decision stage instead of sharing `aspnetcore.endpoint.governance.metadata` with endpoints that declare no governance metadata (#700). Both still fail closed only when `RequireGovernanceMetadata` is enabled; the change makes a pipeline-ordering fault distinguishable from a metadata gap, since they have different causes and different fixes.
* `endpoint.policy_types` is now retained under `AsiBackboneEndpointGovernanceMetadataMode.Reduced` (#698). It was previously dropped, so a host decision policy that varied its outcome by policy type silently stopped seeing the marker under Reduced mode and fell back to uniform behavior — a permissive change produced by a metadata setting rather than a policy one. Reduced mode still drops every other descriptor entry.
* Documented on `MarkGovernancePolicy`, `RequireGovernancePolicyAttribute`, `AsiBackboneTestHarnessPolicyEvaluator`, and `AsiBackboneTestHarnessOptions.SetPolicyResult` that an endpoint's policy type is a marker rather than an evaluation selector (#698). The registered evaluator runs every registered constraint on every governed endpoint; varying behavior by policy requires a host-supplied `IAsiBackboneDecisionPolicy` that reads `endpoint.policy_types`. The Testing harness keeps its per-policy result API, now labeled as simulating that host policy rather than framework behavior.

* **Breaking:** `AsiBackboneGovernanceOutboxOptions.UseClaimLeases` now defaults to `true`, and `ClaimWorkerId` defaults to the machine name and process identifier (#697). Two hosts running the default drain worker against the same durable outbox previously emitted every entry twice. Hosts supplying a custom outbox store that does not implement `IAsiBackboneGovernanceOutboxClaimStore` must set `UseClaimLeases` to `false`; the drain throws rather than falling back, because falling back would restore the duplicate-emission behavior the default exists to prevent. Both shipped stores are claim-capable and need no change.

### Added

* Added `AsiBackboneGovernanceOutboxOptions.ClaimPageSize` (default `10`) so a drain pass leases entries a page at a time instead of holding one lease across the whole batch (#697). A slow emitter can no longer exhaust a single lease partway through a batch and leave later entries reclaimable by a peer while they are still in flight.
* Added `AsiBackboneGovernanceOutboxOptions.MaxClaimAttempts` (default `5`), `DeadLetterOnMaxClaimAttempts`, `MaxClaimAttemptsReasonCode`, and `MaxClaimAttemptsReasonMessage` to bound reclaim (#697). An emitter that hangs or is killed mid-emission leaves an entry claimed but never failed, so its retry count never advances and the retry-based poison-message policy never applies; the claim count does advance on every reclaim. Entries past the threshold are dead-lettered before emission is attempted.

### Fixed

* Preserve delivered and dead-lettered EF Core outbox entries during non-claim saves and status transitions, including stale deferred saves (#695). Terminal no-ops preserve existing evidence and the concurrency stamp; write conflicts still propagate to the caller.

### Compatibility

* The claim-lease default change alters runtime behavior without changing any public signature. It is a behavior break for hosts that supply a non-claim-capable outbox store, and a behavior improvement for every host using the shipped stores. Claim leasing coordinates workers before provider emission; it does not by itself create an exactly-once delivery guarantee.

### Migration

* Update all `AsiBackbone.*` package references from `3.2.3` to `4.0.0` and
  rebuild applications against `AssemblyVersion` `4.0.0.0`.
* Custom outbox stores should implement
  `IAsiBackboneGovernanceOutboxClaimStore`. Hosts may temporarily set
  `UseClaimLeases = false`, accepting duplicate-prone concurrent delivery.
* Review `ClaimWorkerId`, `ClaimPageSize`, `MaxClaimAttempts`, and
  `DeadLetterOnMaxClaimAttempts` against the host's worker and incident model.
* Rename obsolete `RequireGovernancePolicy` endpoint calls to
  `MarkGovernancePolicy`; the replacement records the same policy marker.
* Review the trusted inbound-correlation-ID opt-in and endpoint middleware
  ordering described in the [4.0.0 Migration Guide](docs/articles/upgrade-323-to-400.md).

## [3.2.3] - 2026-08-30

### Release summary

`3.2.3` is a backward-compatible maintenance patch for the stable `3.2.x`
AsiBackbone package family. It carries forward the `3.2.2` runtime and public
API contract while modernizing repository test/coverage infrastructure and
reorganizing documentation ownership, navigation, and release evidence.

No production runtime source files under `src/AsiBackbone.*` changed relative
to `v3.2.2`. Package IDs, public namespaces, public APIs, runtime governance
behavior, the `net10.0` target, and the stable `3.x` binary assembly identity
remain unchanged.

### Changed

* Migrated repository tests from xUnit `3.2.2` / VSTest-oriented execution to
  xUnit `4.0.0` with Microsoft Testing Platform.
* Enabled Microsoft Testing Platform as the repository test runner in
  `global.json`.
* Replaced `coverlet.collector` / `coverlet.msbuild` with `coverlet.MTP` and
  added reusable MTP coverage orchestration.
* Updated CI, release-validation, package-publish, quality-report, and smoke-test
  paths for MTP-compatible execution and coverage gating.
* Defined `AsiBackbone/Learning` as the canonical organization-level
  educational source while keeping `AsiBackbone/AsiBackbone` authoritative for
  package, API, runtime, security, operations, compatibility, release, and
  maintainer documentation.
* Reorganized DocFX information architecture around implementation,
  releases/compatibility, maintainer evidence, and historical records.
* Added documentation-ownership and cross-repository link guardrails while
  preserving historical inbound URLs where appropriate.
* Consolidated the DocFX top navigation into grouped Documentation,
  Releases & Evidence, and Resources menus.
* Refreshed SHA-pinned CodeQL actions from `4.37.7` to `4.37.8`.

### Compatibility

* Package IDs remain unchanged.
* Public namespaces remain unchanged.
* Public APIs remain unchanged.
* Runtime governance behavior remains unchanged.
* Target framework remains `net10.0`.
* `AssemblyVersion` remains `3.0.0.0`.
* `FileVersion` advances to `3.2.3.0`.
* Existing `3.2.x` consumers require no source-code migration solely because
  of this patch release.
* The xUnit/MTP migration is repository test infrastructure and does not expand
  the runtime package contract.
* Authentication, authorization, persistence, signing-key custody, external
  execution, monitoring, and operational safety remain host-owned
  responsibilities.

### Package signing

NuGet package signing remains intentionally deferred while AsiBackbone is
independently maintained. Consumers should continue to use the official NuGet
source, canonical repository and release tag, Source Link metadata, SBOMs, and
provenance artifacts where available as complementary verification signals.

## [3.2.2] - 2026-08-22

### Release summary

`3.2.2` is a backward-compatible maintenance patch for the stable `3.2.x`
AsiBackbone package family. It carries forward the `3.2.1` software contract
while refreshing approved dependencies and SHA-pinned CI, security, and release
tooling.

No runtime source files changed relative to `v3.2.1`. Package IDs, public
namespaces, public APIs, runtime governance behavior, the `net10.0` target, and
the stable `3.x` binary assembly identity remain unchanged.

### Changed

* Updated `Microsoft.EntityFrameworkCore`,
  `Microsoft.EntityFrameworkCore.InMemory`,
  `Microsoft.EntityFrameworkCore.Relational`, and
  `Microsoft.EntityFrameworkCore.Sqlite` from `10.0.10` to `10.0.11`.
* Updated `Microsoft.Extensions.Logging.Abstractions` from `10.0.10` to
  `10.0.11`.
* Updated `Microsoft.NET.Test.Sdk` from `18.8.1` to `18.9.0`.
* Refreshed SHA-pinned GitHub Actions used by CI, release validation, package
  provenance, CodeQL, OpenSSF/OWASP, and workflow-security checks. The current
  release-candidate set includes CodeQL `4.37.7`,
  `actions/attest-build-provenance` `4.2.2`, and Zizmor action `0.6.2`.
* Aligned action version comments with their pinned commit SHAs in package and
  release-validation workflows.
* Normalized `.config/dotnet-tools.json` line endings without changing the
  configured tool version or tool behavior.

### Compatibility

* Package IDs remain unchanged.
* Public namespaces remain unchanged.
* Public APIs remain unchanged.
* Runtime governance behavior remains unchanged.
* Target framework remains `net10.0`.
* `AssemblyVersion` remains `3.0.0.0`.
* `FileVersion` advances to `3.2.2.0`.
* Existing `3.2.x` consumers require no source-code migration solely because
  of this patch release.
* Capability-grant validation profiles introduced in `3.2.0` remain unchanged.
* Canonical organization-owned repository and documentation metadata
  established in `3.2.1` remain unchanged.

### Package signing

NuGet package signing remains intentionally deferred while AsiBackbone is
independently maintained. Consumers should continue to use the official NuGet
source, canonical repository and release tag, Source Link metadata, SBOMs, and
provenance artifacts where available as complementary verification signals.

## [3.2.1] - 2026-08-07

### Release summary

`3.2.1` is a backward-compatible patch release for the stable `3.2.x`
AsiBackbone package family. It marks the transfer of the canonical project
repository from the personal `cdcavell` GitHub namespace to the dedicated
`AsiBackbone` organization.

The release updates repository, documentation, Source Link, citation, SBOM,
validation, workflow, sample, and package metadata to establish
`AsiBackbone/AsiBackbone` as the canonical project location.

No public API, runtime governance behavior, package ID, public namespace,
target-framework, or binary assembly identity change is introduced by this
release.

### Changed

* Updated the canonical repository location from
  `https://github.com/cdcavell/AsiBackbone` to
  `https://github.com/AsiBackbone/AsiBackbone`.
* Updated the canonical GitHub Pages documentation location to
  `https://asibackbone.github.io/AsiBackbone/`.
* Updated NuGet repository and project metadata for newly published packages.
* Updated Source Link validation expectations for `3.2.1` and later releases
  to use the organization-owned canonical repository.
* Updated citation metadata and Zenodo metadata for the organization-owned
  repository and documentation locations.
* Updated SPDX SBOM document namespace and creator metadata to reflect the
  organization-owned project location.
* Updated documentation publishing configuration, repository badges,
  documentation links, security-reporting links, samples, issue references,
  and repository navigation to use the canonical organization locations.
* Updated NetCoreApplicationTemplate references to
  `AsiBackbone/NetCoreApplicationTemplate` where applicable.
* Updated `AsiBackbone.Templates` fallback package references from `3.2.0`
  to `3.2.1`.
* Updated release-facing documentation to classify `3.2.1` as a patch release
  in the stable `3.2.x` line.

### Compatibility

* Package IDs remain unchanged.
* Public namespaces remain unchanged.
* Public APIs remain unchanged.
* Runtime governance behavior remains unchanged.
* Target framework remains `net10.0`.
* `AssemblyVersion` remains `3.0.0.0`.
* `FileVersion` advances to `3.2.1.0`.
* Existing `3.2.x` consumers require no source-code migration.
* Capability-grant validation profiles introduced in `3.2.0` are carried
  forward unchanged.
* Repository-transfer changes affect canonical project, documentation,
  Source Link, citation, SBOM, provenance, and package metadata locations
  rather than the runtime contract.

### Package signing

NuGet package signing remains intentionally deferred while AsiBackbone is
independently maintained. Release integrity continues to rely on the official
NuGet source, the canonical public repository and release tags, Source Link
metadata, SBOM generation, provenance artifacts where available, and
transparent release practices.

## [3.2.0] - 2026-08-02

### Release summary

`3.2.0` is a backward-compatible minor release for the stable `3.x`
AsiBackbone package family. It strengthens capability-grant validation at
consequential execution boundaries by introducing explicit validation
profiles that distinguish strict execution-boundary enforcement from
intentional metadata-only inspection.

The release reduces ambiguity around signed capability grants without
silently changing existing `3.x` behavior. Hosts can now opt into a
clearly named execution-boundary profile that requires proof verification
and enables bounded-use validation by default, while metadata-only
validation remains available through an explicitly named reduced-validation
profile.

AsiBackbone continues to provide governance and accountability primitives
rather than replacing host authentication, authorization, durable replay
storage, signature-key custody, external execution controls, or compliance
responsibility.

### Added

* Added `CapabilityGrantValidationOptions.CreateExecutionBoundary(...)`
  for consequential execution and operational-gateway validation. (#649)
* Added `CapabilityGrantValidationOptions.CreateMetadataValidation(...)`
  for intentional structural, temporal, scope, policy, and binding
  validation without proof or bounded-use enforcement. (#649)
* Added execution-boundary defaults that require signed-artifact proof
  verification and enable bounded-use validation with a default maximum
  use count of one. (#649)
* Added explicit support for hosts to disable the execution-boundary
  bounded-use check when replay or use enforcement is owned atomically by
  another trusted host boundary. (#649)
* Added focused tests covering validation-profile defaults, missing proof
  verification, unavailable bounded-use storage, metadata-only validation,
  and preservation of the legacy no-options behavior. (#649)
* Added documentation describing execution-boundary, metadata-only, and
  backward-compatible `Create(...)` validation semantics. (#649)
* Added `3.x` migration guidance for consumers adopting the explicit
  validation profiles. (#649)

### Changed

* Updated execution-boundary guidance and examples to prefer
  `CreateExecutionBoundary(...)` and to proceed only when
  `CapabilityGrantValidationResult.ShouldAllow` is `true`. (#649)
* Clarified that `CapabilityGrantValidator.ValidateAsync(signedGrant)`
  without explicit validation options preserves the existing `3.x`
  metadata-oriented behavior and does not automatically verify proof or
  perform bounded-use/replay checks. (#649)
* Clarified metadata-only validation semantics so a successful result is
  not interpreted as proof authenticity, replay resistance,
  authentication, authorization, or permission to execute an external
  action. (#649)
* Updated `SQLitePCLRaw.bundle_e_sqlite3` from `3.0.3` to `3.0.4` and
  refreshed the affected reproducible NuGet lock files.
* Updated repository GitHub Actions dependencies, including CodeQL,
  OpenSSF Scorecard, Zizmor, checkout, and .NET setup actions.
* Preserved the existing `CapabilityGrantValidationOptions.Create(...)`
  defaults and the no-options `ValidateAsync(...)` path for compatibility
  throughout the `3.x` line.

### Fixed

* Fixed PowerShell environment-variable expansion in the quality-report
  workflow so Core branch-coverage validation receives the configured
  project, configuration, coverage-output, threshold, and workspace
  values correctly.
* Updated the corresponding quality-report coverage input path to use
  the corrected PowerShell environment-variable syntax.

### Compatibility

* Package IDs and public namespaces remain unchanged.
* The target framework remains `net10.0`.
* `AssemblyVersion` remains `3.0.0.0` for compatible `3.x` releases.
* The new capability-grant validation profiles are additive.
* Existing consumers using `CapabilityGrantValidationOptions.Create(...)`
  retain their current validation behavior.
* Existing consumers using `ValidateAsync(signedGrant)` without explicit
  options are not silently moved to proof or bounded-use enforcement.
* Hosts remain responsible for authentication, authorization, durable and
  concurrency-safe replay protection, signing-key trust, persistence,
  external execution, and operational safety controls.


## [3.1.0] - 2026-07-20

### Release summary

`3.1.0` is a backward-compatible minor release for the stable `3.x`
AsiBackbone package family. It expands the stable public surface around
host execution accountability, capability-proof trust policy, and
ASP.NET Core actor classification while preserving package IDs, public
namespaces, the `net10.0` target, and the stable `AssemblyVersion` of
`3.0.0.0`.

The release strengthens the evidence chain between governance decisions
and host-owned execution outcomes without transferring execution,
authentication, authorization, persistence, key custody, monitoring, or
compliance responsibility from the consuming host to AsiBackbone.

### Added

* Added `GovernedOperationExecutionReceipt`, a provider-neutral completion
  receipt for binding governance lifecycle evidence to one host-owned
  execution attempt. (#634)
* Added `GovernedOperationPersistenceOutcome` with explicit outcomes for
  committed, failed, rolled-back, and completed-without-mutation
  execution attempts. (#634)
* Added canonical execution-receipt payload construction suitable for
  hashing, signing, verification, and durable evidence workflows. (#634)
* Added stable host-accountability metadata keys and lifecycle helpers
  that preserve decision correlation while linking logical execution,
  retry attempt, and optional host mutation batch identifiers. (#634)
* Added optional capability-proof trust pins for signing key ID, key
  version, proof policy version, proof policy hash, verification
  provider, and proof hash algorithm. (#638)
* Added a provider-neutral `VerificationPolicyContext` to capability-proof
  validation so proof-signing metadata can be constrained independently
  from capability-grant policy metadata. (#638)
* Added conservative ASP.NET Core actor-type claim controls through
  `AllowedActorTypesFromClaims` and
  `DefaultAuthenticatedActorType`. (#639)
* Added explicit host opt-in before `System`, `Service`, `Agent`, or
  `Unknown` actor types supplied through HTTP claims are honored. (#639)
* Added documentation and tests covering trusted actor-type claim
  boundaries, capability-proof trust pinning, host mutation
  accountability, and audit-integrity sequence handling.
* Added an isolated, source-neutral NCAT audit-completion reference
  adapter and test project outside the required AsiBackbone package
  graph. The adapter is sample-only and non-packable. (#636)
* Added property-based tests for governance metadata normalization,
  including idempotence and bounded-output properties.
* Added OpenSSF Scorecard, workflow-security, actionlint/Zizmor, and
  OWASP Dependency-Check workflows for complementary repository and
  supply-chain analysis.
* Added reproducible NuGet restore lock files across source, test,
  benchmark, sample, and platform-specific Aspire projects.

### Changed

* Promoted central package version metadata from `3.0.1` to `3.1.0`.
* Updated `FileVersion` to `3.1.0.0` while preserving
  `AssemblyVersion` at `3.0.0.0` for the compatible `3.x` binary line.
* Updated citation metadata, Zenodo metadata, template fallback package
  references, Source Link validation defaults, README release posture,
  documentation navigation, release guidance, and consumer verification
  documentation for `3.1.0`.
* Changed claim-based actor classification to accept only defined actor
  types explicitly permitted by the host-configured allow-list.
* Changed the conservative actor-type claim default to accept only
  `Human`; other actor categories require explicit host authorization.
* Changed unrecognized, undefined, or disallowed actor-type claim values
  to fall back to `DefaultAuthenticatedActorType`.
* Updated dependency-management workflows to use reproducible locked
  restores and recognize solution, platform-specific lock-file, and
  dependency-related path changes.
* Moved scheduled Dependabot updates to Friday so dependency changes can
  be reviewed before weekend security scans.
* Scoped GitHub Actions permissions more narrowly across CI,
  documentation, quality-report, package-publishing, and attestation
  jobs.
* Updated selected GitHub Actions to immutable versions or digests where
  appropriate.

### Fixed

* Fixed audit-integrity verification so the outer verification loop has
  sole ownership of recording accepted sequence values. (#640)
* Fixed duplicate audit sequence handling so repeated values are
  classified consistently as `ForkedChain` before continuity checks are
  evaluated. (#640)
* Removed the temporary add/remove accepted-sequence pattern from
  individual audit-link verification. (#640)
* Fixed the hosted governance outbox worker leaving a losing polling
  delay scheduled after an options-change signal completed first. The
  delay is now canceled and disposed before returning. (#641)
* Removed a redundant capability-validation verification-action
  pass-through helper while preserving existing validation behavior.
  (#641)
* Fixed GitHub Actions permission findings by moving privileged
  permissions to only the jobs that require them.
* Fixed unsafe GitHub Actions expression expansion that could permit
  workflow command or script injection.
* Fixed release-workflow PowerShell environment-variable interpolation
  that previously used non-interpolating string syntax.
* Fixed OpenSSF Scorecard workflow parsing and SARIF-upload behavior.
* Fixed dependency-scanning noise caused by cross-ecosystem CVE
  associations by adding narrow, documented, expiring suppressions.
* Removed the redundant explicit Source Link package dependency while
  preserving the Source Link support supplied by the .NET SDK.

### Security and governance hardening

* Privileged actor classifications supplied through HTTP claims are no
  longer trusted merely because their text parses as an enum value.
* Hosts must establish a trusted identity-provider or host-generated
  claim boundary before permitting non-human actor categories.
* Capability proofs may now be restricted to an expected signing
  authority, key version, policy identity, provider, and hash algorithm.
* A cryptographically valid proof can be rejected when its signing
  metadata does not satisfy the host's configured trust policy.
* Governed execution receipts carry minimized opaque identifiers,
  counts, hashes, timestamps, provider information, and bounded metadata
  instead of copying raw application values into AsiBackbone.
* Audit-integrity duplicate and fork classification is deterministic and
  retains stable failure codes.
* Repository workflows apply narrower token permissions and stronger
  dependency and action pinning.
* Reviewed OWASP suppressions are package-specific, ecosystem-specific,
  documented, and expiration-bound.
* NuGet package signing remains intentionally deferred while AsiBackbone
  is independently maintained. Official NuGet publication, the public
  repository, release tags, Source Link, SBOMs, provenance, and
  reproducible release practices remain the current supply-chain
  verification posture.

### Compatibility notes

* Package IDs and public namespaces remain unchanged.
* The target framework remains `net10.0`.
* `AssemblyVersion` remains `3.0.0.0`; `FileVersion` advances to
  `3.1.0.0`.
* The new Core and ASP.NET Core public APIs are additive.
* Hosts that currently map `System`, `Service`, `Agent`, or `Unknown`
  from a trusted actor-type claim must explicitly add those values to
  `AllowedActorTypesFromClaims`.
* Without explicit actor-type opt-in, authenticated claim mapping falls
  back to `DefaultAuthenticatedActorType`, which defaults to `Human`.
* Capability-proof trust pins are optional. Existing consumers that do
  not configure them retain the previous proof-verification behavior.
* `GovernedOperationExecutionReceipt` does not persist host mutations,
  authenticate actors, authorize execution, manage transactions, or
  replace the host's authoritative audit store.
* The NCAT audit-completion adapter is sample-only and non-packable; it
  does not add NCAT to the stable package dependency graph.
* No production key-management, host execution, robotics, legal, or
  compliance capability is introduced by this release.

### Validation

* Release validation covers locked restore, Debug and Release solution
  builds, formatting, analyzers, tests, property-based tests, coverage
  gates, Core branch coverage, XML-documentation inventory, API
  compatibility, package creation, generated NuGet metadata, template
  and consumer smoke tests, version consistency, DocFX, documentation
  release-claim validation, CodeQL, dependency review, OpenSSF
  Scorecard, actionlint/Zizmor, OWASP Dependency-Check, SBOM generation,
  and provenance handling where supported.
* After publication, Source Link repository commit metadata can be
  validated with:

```powershell
./scripts/Validate-Source-Link-commit-metadata.ps1 -Version 3.1.0
```

## [3.0.1] - 2026-07-13

### Release summary

`3.0.1` is a compatible patch release for the stable `3.0.x` AsiBackbone package family. It hardens threat-assessment validation, protects framework-generated threat provenance, and ensures restrictive threat decisions retain the reason associated with the outcome that was actually selected.

This release does not add a new stable public feature surface. Package IDs, public namespaces, the `net10.0` target, and the host-owned execution boundary remain unchanged.

### Changed

* Promoted central package version metadata from `3.0.0` to `3.0.1`.
* Updated `FileVersion` to `3.0.1.0` while preserving `AssemblyVersion` at `3.0.0.0` for compatible `3.x` releases.
* Updated citation metadata, Zenodo metadata, template fallback package references, Source Link validation defaults, README release posture, DocFX navigation, release guidance, and consumer verification documentation for `3.0.1`.
* Defined the complete normalized, case-insensitive `threat.*` metadata namespace as framework-owned provenance.

### Fixed

* Fixed undefined numeric `ThreatSeverity` and `GovernanceDecisionOutcome` values being accepted during `ThreatAssessment` construction. Invalid values now fail explicitly and follow the existing fail-closed contributor-exception path when produced inside a registered contributor. (#612)
* Fixed contributor metadata being able to overwrite canonical threat provenance fields such as `threat.category`, `threat.severity`, `threat.recommended_outcome`, `threat.effective_outcome`, `threat.confidence`, and `threat.contributor`. (#613)
* Fixed earlier warning reasons being attached to later `Deferred`, `AcknowledgmentRequired`, or `EscalationRecommended` outcomes. The evaluator now retains the first contributor reason matching the selected restrictive outcome in deterministic registration order. (#614)
* Preserved existing multi-reason denial aggregation, warning-only aggregation, cancellation propagation, and critical runtime failure propagation.

### Security and governance hardening

* Invalid threat-assessment enum values can no longer enter the decision pipeline as apparently valid governance data.
* Framework-generated threat provenance remains authoritative and cannot be replaced by contributor-supplied `threat.*` metadata.
* Restrictive non-denial decisions now explain the outcome that actually blocked or redirected execution, improving audit, telemetry, and API-response integrity.
* NuGet package signing remains intentionally deferred while AsiBackbone is independently maintained; official NuGet publication, the public repository, release tags, Source Link, SBOMs, provenance, and reproducible release practices remain the current supply-chain verification posture.

### Compatibility notes

* Package IDs and public namespaces remain unchanged.
* The target framework remains `net10.0`.
* `AssemblyVersion` remains `3.0.0.0`; `FileVersion` advances to `3.0.1.0`.
* Callers that pass undefined or deserialized numeric enum values into `ThreatAssessment` may now receive `ArgumentOutOfRangeException`.
* Contributors using custom metadata keys beginning with `threat.` must move those fields to a host-owned or extension-owned namespace.
* No production key-management, replay-protection, host execution, robotics, legal, or compliance capability is introduced by this patch.

### Validation

* Release validation covers Debug and Release solution builds, formatting, analyzers, tests, coverage gates, Core branch coverage, XML-documentation inventory, API compatibility, package creation, NuGet metadata, template and consumer smoke tests, version consistency, DocFX, documentation release-claim validation, CodeQL, dependency review, SBOM generation, and provenance handling where supported.
* After publication, Source Link repository commit metadata can be validated with:

```powershell
./scripts/Validate-Source-Link-commit-metadata.ps1 -Version 3.0.1
```
## [3.0.0] - 2026-07-13

### Release summary

`3.0.0` establishes the stable `3.x` AsiBackbone package family and advances the project as a provider-neutral Accountable Systems Infrastructure governance spine for governed .NET decision flow.

This is a major release because it:

* starts a new binary identity line with `AssemblyVersion` `3.0.0.0`;
* intentionally targets `.NET 10` through `net10.0`;
* changes empty-policy and eligible constraint-exception handling to fail closed by default;
* adds threat-model, metadata-sanitation, regulated-governance, durable outbox coordination, signing, verification, and release-quality hardening.

The existing `AsiBackbone.*` package IDs and public namespaces remain unchanged. Consumers should update package references, rebuild, and validate host behavior, especially policy defaults, durable outbox processing, signing configuration, and assembly-loading assumptions.

### Added

* Added threat-model extension points through `IThreatModelContributor<TContext>`, `ThreatAssessment`, `ThreatSeverity`, and conventional threat categories.
* Added provider-neutral governance metadata classification and sanitation abstractions with ordered allow, warn, redact, drop, and deny behavior.
* Added `DefaultGovernanceMetadataSanitizer` with post-sanitation metadata-budget enforcement and fail-closed denial behavior.
* Added the regulated governance deployment profile through `AddAsiBackboneRegulatedGovernance()` and `UseRegulatedGovernanceProfile()`.
* Added explicit strict-governance profile helpers through `AddAsiBackboneStrictGovernance()` and `UseStrictGovernanceProfile()`.
* Added provider-neutral governance outbox claim and lease models through `IAsiBackboneGovernanceOutboxClaimStore`.
* Added opt-in claim-based outbox draining with worker identity, opaque claim tokens, lease expiration, and claim-attempt tracking.
* Added `IAsiBackboneGovernanceOutboxClaimOutcomeStore` with explicit `Applied`, `StaleClaim`, `Terminal`, `ConcurrencyLost`, and `Missing` transition outcomes.
* Added provider-neutral poison-message and maximum failed-attempt controls for governance outbox draining.
* Added `InMemoryCapabilityGrantUseStore` as a non-durable reference implementation for tests, samples, smoke tests, and local replay validation.
* Added configurable `CapabilityGrantValidationOptions.AllowedClockSkew` while preserving zero-skew behavior by default.
* Added persistence of audit-ledger signing hash, key version, provider, and signing timestamp through the EF Core audit store.
* Added shared `AsiBackboneIdentifierLimits.MaximumLength` guidance for bounded identifiers.
* Added bounded exponential managed-key retry backoff with jitter and the `MaxRetryDelay` configuration boundary.
* Added a provider-neutral managed-key metadata allowlist for safe region, zone, service, request, status, and key-state diagnostics.
* Added an explicit `LocalDevelopmentSigningOptions.MinimumKeySizeBits` contract for local-development RSA keys.
* Added reusable framework-neutral contract fixtures under `AsiBackbone.Testing.Contracts`.
* Added a 3.0.0 consumer verification guide covering package source, package IDs, Source Link, SBOMs, provenance, target framework, and deferred package signing.
* Added regulated signing and storage verification guidance covering canonical hashing, signature verification, retention, key rotation, revocation, hash chains, and external anchoring.
* Added a governance and standards crosswalk covering major AI governance, cybersecurity, privacy, and interoperability references without claiming certification.
* Added Debug solution build coverage validation and reviewed exclusions.
* Added tracked XML-documentation and package-specific coverage baselines.
* Added targeted mutation-analysis reports for Core, ASP.NET Core, managed-key metadata boundaries, and OpenTelemetry event-name mapping.
* Added automated validation for stale evergreen current-release documentation claims.

### Changed

* Promoted central package version metadata from `2.3.0` to `3.0.0`.
* Updated `AssemblyVersion` from `2.0.0.0` to `3.0.0.0`.
* Updated `FileVersion` to `3.0.0.0`.
* Updated `CITATION.cff` and `.zenodo.json` for the `3.0.0` release.
* Confirmed `net10.0` as the intentional target framework for the `3.0.x` package family.
* Changed `AsiBackbonePolicyEvaluatorOptions.DenyWhenNoConstraints` to default to `true`.
* Changed `AsiBackbonePolicyEvaluatorOptions.TreatConstraintExceptionAsDenial` to default to `true`.
* Preserved explicit opt-outs for hosts that intentionally require permissive empty-policy evaluation or propagated constraint exceptions.
* Hardened threat-contributor exception handling so eligible contributor failures default to denied governance outcomes while cancellation and critical runtime failures continue to propagate.
* Froze policy-evaluator options after successful validation so constructed evaluators cannot observe later caller-side configuration drift.
* Changed the default local-development and managed-key signature descriptors to RSA-PSS terminology.
* Changed local-development signing and verification to use RSA-PSS with SHA-256.
* Changed local-development signing key configuration so values below 2048 bits fail explicitly instead of being silently replaced with the default.
* Changed managed-key retries from a fixed delay to bounded exponential backoff with jitter.
* Changed managed-key provider metadata handling from permissive normalization to a narrow, bounded allowlist.
* Changed the hosted governance outbox worker so runtime `Enabled` changes can pause, enable, and re-enable draining without restarting the process.
* Clarified that disabling the hosted drain prevents subsequent cycles but does not cancel a cycle already in progress.
* Defined non-claim EF Core outbox concurrency conflicts as caller-owned and preserved the original `DbUpdateConcurrencyException`.
* Retained the provider-neutral EF Core per-row claim implementation after performance evaluation; future bulk-claim optimization remains a provider-specific extension boundary.
* Updated README, package documentation, DocFX navigation, release guidance, templates, Source Link defaults, security posture, governance wording, and current-release claims for the `3.x` line.
* Documented that NuGet package signing is intentionally deferred while AsiBackbone remains independently maintained.

### Fixed

* Fixed fail-open empty-policy behavior by making denial the default when no constraints are configured.
* Fixed ambiguity around ordinary constraint failures by making eligible exceptions auditable denied decisions by default.
* Fixed local-development hash comparison by using fixed-time comparison for verification hashes.
* Fixed hostile client correlation values reaching governance, logging, or persistence boundaries by rejecting overlength, whitespace-only, and control-character-containing values.
* Fixed EF Core audit append failures exposing raw provider exception messages through returned operation results.
* Fixed EF Core audit persistence so verification-relevant signing metadata survives durable round trips.
* Fixed outbox claimed-transition attribution so a losing worker cannot report another worker's durable success as its own.
* Fixed stale, superseded, terminal, deleted-row, and optimistic-concurrency claim-transition handling through explicit durable outcomes.
* Fixed startup-disabled outbox workers terminating instead of remaining available for runtime re-enablement.
* Fixed local-development signing key configuration errors being hidden by silent coercion.
* Fixed local-development signing disposal so repeated and simple concurrent disposal remains idempotent.
* Fixed managed-key provider metadata exposure by dropping unrecognized, sensitive, malformed, oversized, or control-character-containing fields.
* Fixed retry coordination pressure caused by fixed managed-key delays.
* Fixed template fallback package references so generated fallback projects use `3.0.0`.
* Fixed Source Link validation defaults so post-publication validation targets `3.0.0`.
* Fixed package publication discovery so template payload projects cannot enter the package publishing candidate set.
* Fixed stale current-release documentation that still presented historical `1.x` or `2.x` lines as current.
* Fixed package-signing documentation so SBOMs and provenance are not described as signed-package guarantees.

### Security and governance hardening

* Empty policies and eligible policy failures now fail closed by default.
* Threat-model contributors run ahead of ordinary constraint composition and cannot be silently downgraded from actionable threat results to pure allow decisions.
* Regulated-profile metadata is sanitized before policy evaluation, capability validation, audit emission, acknowledgment challenge creation, or endpoint execution.
* Client-supplied correlation identifiers are treated as untrusted boundary data.
* Managed-key provider metadata is minimized through an explicit allowlist and bounded size limits.
* Local-development RSA keys require a minimum size of 2048 bits.
* Audit-ledger signing metadata remains queryable for later signature verification, key-rotation review, and incident analysis.
* Outbox poison-message handling provides stable terminal reason codes while leaving alerting, replay, incident handling, and manual remediation host-owned.
* Package signing remains deferred; the current supply-chain trust posture relies on official NuGet publication, the public repository, release tags, Source Link, SBOMs, provenance, and reproducible release practices.

### Reliability and concurrency

* Outbox claim leases provide explicit worker ownership before provider emission.
* Claimed transitions can distinguish applied writes from stale claims, durable terminal rows, concurrency winners, and deleted entries.
* Non-claim EF Core mutations continue to surface optimistic-concurrency exceptions without hidden retries.
* Runtime outbox enable, disable, and re-enable changes do not create scopes or resolve scoped stores while disabled.
* Managed-key retry waits increase with bounded jitter and remain cancellation-aware.
* Policy-evaluator configuration is stable after construction.
* Local-development RSA operations and disposal use synchronized lifecycle access.

### Performance and quality

* Verified that the provider-neutral EF Core claim path uses one candidate query plus one read and one optimistic-concurrency update per successful claim.
* Documented the resulting `1 + 2N` command shape for uncontended claim batches.
* Retained provider-neutral behavior rather than adding unverified provider-conditional raw SQL.
* Reduced policy evaluator, endpoint-governance, audit-residue, reason-normalization, OpenTelemetry mapping, and metadata-classification complexity or allocation pressure.
* Expanded BenchmarkDotNet coverage for evaluator composition, first-denial short-circuiting, governance decisions, operation results, and audit residue creation.
* Added deterministic branch and lifecycle coverage across Core, ASP.NET Core, EF Core, OpenTelemetry, analyzers, testing contracts, in-memory storage, and signing packages.
* Added package-specific line-coverage baselines alongside the repository-wide coverage gate and Core branch-coverage gate.
* Added tracked XML-documentation debt validation so new public API documentation gaps cannot silently increase.
* Added release-line documentation validation to detect stale current-version claims.

### Documentation

* Added 3.0.0 release notes, release readiness, and consumer verification guidance.
* Added target-framework support guidance documenting the `.NET 10+` boundary.
* Added production managed-key integration guidance while preserving provider-neutral key custody.
* Added regulated deployment, signing verification, storage, metadata sanitation, threat modeling, and outbox-delivery guidance.
* Added explicit host-responsibility boundaries for authentication, authorization, policy registration, execution enforcement, durable storage, key custody, replay protection, monitoring, incident response, legal review, and compliance interpretation.
* Clarified that AsiBackbone is a governance spine rather than an intelligence engine, AI model host, robot controller, compliance certification, or complete tamper-evidence platform.
* Clarified that signed, verified, chained, retained, immutable, externally anchored, legally admissible, and compliance-approved are separate claims.
* Documented the decision to defer NuGet package signing while the project remains solo-maintained.

### Compatibility notes

* Package IDs remain unchanged.
* Public namespaces remain unchanged.
* No broad package rename or namespace migration is included.
* The package family intentionally targets `net10.0`; consumers require a .NET 10 SDK/runtime or later.
* `AssemblyVersion` changes to `3.0.0.0`; consumers should rebuild and validate strict assembly loading, plugin discovery, binding redirects, and binary compatibility assumptions.
* `DenyWhenNoConstraints` now defaults to `true`. Hosts requiring permissive empty-policy behavior must explicitly set it to `false`.
* `TreatConstraintExceptionAsDenial` now defaults to `true`. Hosts requiring fail-fast propagation must explicitly set it to `false`.
* Local-development RSA key sizes below 2048 bits now fail configuration validation rather than silently using 2048 bits.
* Local-development signing uses RSA-PSS by default; fixtures expecting the previous PKCS#1 v1.5 descriptor should be regenerated or explicitly configured for a test-only compatibility path.
* Managed-key retry timing is no longer fixed when retry delay is enabled.
* Existing outbox claim convenience methods remain available; outcome-aware consumers can opt into the new explicit transition-result contract.
* `InMemoryCapabilityGrantUseStore` remains non-durable and is not production replay protection.
* Strict and regulated governance profiles do not replace host-owned authentication, authorization, policy, persistence, signing, monitoring, or execution controls.
* Event Hubs, Purview, Azure-specific non-signing adapters, Aspire runtime packages, robotics, immutable storage, and additional provider packages remain outside the stable contract unless separately reviewed and released.

### Validation

* Release candidates are validated through Debug and Release solution builds, formatting, unit tests, repository and package coverage gates, Core branch coverage, XML-documentation debt validation, CodeQL, dependency review, package creation, NuGet metadata checks, SBOM generation, template smoke validation, external-consumer smoke tests, stable-package integration tests, version consistency, DocFX generation, documentation release-claim validation, and provenance handling where supported.
* Release validation confirms that package metadata, README content, release notes, release readiness, templates, Source Link defaults, consumer verification guidance, and this changelog agree on the `3.0.0` / `3.x` release posture.
* After publication, Source Link repository commit metadata can be validated with:

```powershell
./scripts/Validate-Source-Link-commit-metadata.ps1 -Version 3.0.0
```

## [2.3.0] - 2026-07-06

### Release summary

`2.3.0` is a compatible minor release for the stable `2.x` package family.

This release preserves the `2.0.0` public package and namespace boundary while adding host-facing governance guardrails, safer managed-key signing defaults, diagnostic policy signals, outbox/query hardening, endpoint-governance validation cleanup, template fallback alignment, tests, and release metadata alignment.

### Added

* Added optional `GovernanceMetadataBudget` and `GovernanceMetadataBudgetValidator` helper APIs for host-owned metadata count, key length, value length, serialized-size, and reserved-key validation.
* Added opt-in `AsiBackbonePolicyEvaluatorOptions.TreatConstraintExceptionAsDenial` behavior so hosts can convert constraint exceptions into denied governance decisions with configured safe reason codes.
* Added managed-key local-validation helpers through `CreateLocalValidation(...)` and `AddAsiBackboneManagedKeySigningForLocalValidation(...)` for samples, tests, diagnostics, and explicit host fallback policies.
* Added warning-level logging when policy evaluation runs with zero constraints while permissive empty-policy behavior remains enabled.
* Added an outbox claim/lease design record documenting future opt-in multi-worker claim behavior without mutating existing find/read APIs.
* Added focused tests for metadata budgets, constraint-exception handling, managed-key fail-closed defaults, empty-policy warning diagnostics, EF Core outbox ordering/max-count behavior, template fallback versions, and collection-backed governance reason normalization.
* Added `2.3.0` release notes and a `2.3.0` release readiness record.

### Changed

* Promoted central package version metadata from `2.2.1` to `2.3.0` while preserving `AssemblyVersion` as `2.0.0.0` for the compatible stable `2.x` line.
* Updated `FileVersion` to `2.3.0.0`.
* Updated `CITATION.cff` and `.zenodo.json` for the `2.3.0` release.
* Updated README, documentation home, article index, DocFX article navigation, release validation, API compatibility / SemVer guidance, template documentation, release notes, release readiness guidance, template fallback package versions, and Source Link validation defaults for the `2.3.0` package family.
* Changed managed-key signing to fail closed by default by making `ManagedKeySigningOptions.ReturnUnsignedOnFailure` default to `false` in production-oriented paths.
* Removed repeated endpoint-governance option validation from the request path while preserving fail-closed startup/configured-options validation.
* Pushed EF Core governance outbox pending and retry-ready filtering, ordering, and `Take(maxCount)` into database queries before materialization.
* Added deterministic `OutboxEntryId` tie-breakers and related index coverage guidance for provider-neutral outbox drain paths.
* Updated template fallback package references from `2.2.1` to `2.3.0`.

### Fixed

* Fixed template fallback package version drift so generated fallback `.csproj` files use the repository package version.
* Preserved empty and all-null governance decision reason fallback behavior while optimizing collection-backed reason normalization to use a single enumeration pass for non-empty `ICollection<OperationReason>` inputs.
* Preserved cancellation propagation for `OperationCanceledException` in the new constraint-exception policy path.
* Preserved default permissive empty-policy behavior while documenting it as a named sharp edge and recommending fail-closed configuration/startup validation.
* Preserved endpoint-governance configuration validation through registration/configured-options validation and `ValidateOnStart` rather than per-request validation.

### Security and governance hardening

* Managed-key signing now fails closed by default in production-oriented registration paths; hosts that intentionally need unsigned failure metadata should opt into local-validation or explicit fallback behavior.
* Metadata budget validation provides a host-owned guardrail for audit, telemetry, and signing metadata before durable or external-provider boundaries.
* Constraint-exception denial conversion is opt-in and uses safe, stable reason codes without exposing exception details through public decision reasons.
* Empty-policy warning diagnostics make permissive no-constraint evaluation visible without changing the existing default allow behavior.

### Performance and reliability

* Reduced EF Core outbox selection materialization pressure by applying filtering, ordering, and max-count limits in the database query.
* Reduced endpoint-governance request-path overhead by relying on startup/configured-options validation rather than repeated per-request validation.
* Reduced governance decision reason normalization enumeration for collection-backed reason inputs.
* Incorporated dependency/tooling updates for BenchmarkDotNet, dotnet-stryker, Roslyn analyzer packages, and CodeQL actions.

### Compatibility notes

* Existing `2.0.x`, `2.1.x`, `2.2.0`, and `2.2.1` consumers should continue to compile against existing APIs.
* `2.3.0` is a minor release because it includes optional public/helper APIs, host-facing option surfaces, validation helpers, implementation hardening, tests, documentation, and release metadata alignment.
* No package ID or namespace changes are included.
* No public API removals or renamed public APIs are intended.
* `AssemblyVersion` remains `2.0.0.0` for the compatible stable `2.x` line.
* Hosts using `AsiBackbone.Signing.ManagedKey` should review the managed-key fail-closed default and opt into local-validation/fallback behavior only when unsigned failure metadata is intentionally required.

## [2.2.1] - 2026-07-03

### Release summary

`2.2.1` is a compatible patch release for the stable `2.x` package family.

This release preserves the `2.0.0` public package and namespace boundary while adding BenchmarkDotNet allocation baselines and reducing allocation pressure across outbox drain, endpoint governance, policy evaluation, and audit residue decision-record hot paths. No public API expansion, package ID change, or namespace change is intended.

### Added

* Added BenchmarkDotNet allocation baselines for policy evaluation, endpoint governance, outbox drain, scoped outbox drain, and audit residue creation.
* Added benchmark documentation and profiling guidance for repeatable allocation measurement.
* Added focused tests for allocation-sensitive hot-path behavior and branch coverage preservation.
* Added release notes and a release readiness record for the `2.2.1` release.

### Changed

* Promoted central package version metadata from `2.2.0` to `2.2.1` while preserving `AssemblyVersion` as `2.0.0.0`.
* Updated `FileVersion` to `2.2.1.0`.
* Updated `CITATION.cff` and `.zenodo.json` for the `2.2.1` release.
* Updated README, documentation home, article index, DocFX navigation, release validation, API compatibility / SemVer guidance, release notes, release readiness guidance, and Source Link validation defaults.

### Performance

* Reduced allocation pressure in provider-neutral outbox drain batch handling.
* Reduced endpoint governance hot-path allocations through descriptor metadata caching and deferred fallback object creation.
* Reduced policy evaluator allocation overhead by reusing pass-through constraint results and avoiding eager reason-list allocation.
* Reduced audit residue decision-record allocation by reusing immutable reason-code collections and replacing hot-path enum formatting with stable outcome-name helpers.

### Compatibility notes

* Existing stable `2.0.x`, `2.1.x`, and `2.2.0` consumers should be able to upgrade to `2.2.1` without required source-code changes.
* `2.2.1` is a patch release because it focuses on benchmark-backed implementation hardening, allocation reduction, tests, documentation, and release metadata alignment.
* `AssemblyVersion` remains `2.0.0.0` for the compatible stable `2.x` line.

## [2.2.0] - 2026-07-01

### Release summary

`2.2.0` is a compatible minor release for the stable `2.x` package family.

This release preserves the `2.0.0` public package and namespace boundary while adding opt-in endpoint-governance reduced metadata mode and incorporating endpoint governance and Core decision hot-path allocation refinements.

### Added

* Added `AsiBackboneEndpointGovernanceMetadataMode` with default `Full` behavior and opt-in `Reduced` behavior.
* Added `AsiBackboneEndpointGovernanceOptions.MetadataMode` so high-throughput ASP.NET Core hosts can forward reduced endpoint metadata through governance evaluation, audit residue, acknowledgment challenge metadata, and development diagnostics.
* Added focused tests for default full metadata, reduced descriptor metadata, reduced evaluator metadata, and reduced development diagnostic metadata.
* Added release notes and a release readiness record for the `2.2.0` release.

### Changed

* Promoted central package version metadata from `2.1.1` to `2.2.0` while preserving `AssemblyVersion` as `2.0.0.0`.
* Updated `FileVersion` to `2.2.0.0`.
* Updated `CITATION.cff` and `.zenodo.json` for the `2.2.0` release.
* Updated README, documentation home, article index, DocFX navigation, release validation, API compatibility / SemVer guidance, release notes, release readiness guidance, and Source Link validation defaults.

### Performance

* Reduced repeated optional dependency resolution in endpoint governance evaluation.
* Reduced avoidable allocation churn in `GovernanceDecision.NormalizeReasons`.
* Added reduced endpoint-governance metadata mode for measured high-throughput production paths that can safely operate with only `endpoint.operation_name` metadata.

### Compatibility notes

* Existing stable `2.0.x` and `2.1.x` consumers should be able to upgrade to `2.2.0` without required source-code changes.
* `2.2.0` is a minor release because it includes backward-compatible public APIs and options.
* `AssemblyVersion` remains `2.0.0.0` for the compatible stable `2.x` line.

## [2.1.1] - 2026-06-28

### Fixed
- Updated the package README image markup for NuGet.org compatibility.
- Replaced unsupported HTML image/alignment tags with standard Markdown image syntax so the social preview image renders correctly on the NuGet package page instead of appearing as literal HTML text.
- Adjusted the README image reference to use a NuGet-compatible hosted image URL.

## [2.1.0] - 2026-06-28

### Release summary

`2.1.0` is a compatible minor release for the stable `2.x` package family.

This release preserves the `2.0.0` public package and namespace boundary while adding backward-compatible policy-pipeline ergonomics, audit-residue construction helpers, benchmark guidance, custom decision-policy examples, documentation alignment, and in-memory outbox hardening.

### Added

* Added `AsiBackbonePolicyEvaluatorOptions.ShortCircuitOnFirstDenial`, defaulting to `false`, so existing full constraint aggregation remains the default audit-friendly behavior.
* Added ASP.NET Core endpoint metadata support for the optional first-denial fast-abort preference through attribute, route-builder extension, endpoint descriptor, and descriptor metadata surfaces.
* Added `AuditResidueBuilder` as a fluent construction path for complex audit residue values while preserving existing immutable `AuditResidue.Create`, `FromDecision`, and `FromConstraint` factories.
* Added an isolated benchmark console project for core policy-pipeline measurement under `benchmarks/AsiBackbone.Benchmarks`.
* Added benchmark scenarios for policy evaluation, policy composition, and audit residue creation.
* Added custom decision-policy examples covering strict deny-wins composition, warning preservation, regional/local overlays, acknowledgment-required outcomes, gateway readiness checks, and latency-sensitive orchestration.
* Added release notes and a release readiness record for the `2.1.0` release.

### Changed

* Promoted central package version metadata from `2.0.2` to `2.1.0` while preserving `AssemblyVersion` as `2.0.0.0` for the compatible stable `2.x` line.
* Updated `FileVersion` to `2.1.0.0`.
* Updated `CITATION.cff` and `.zenodo.json` for the `2.1.0` release.
* Updated README, documentation home, article index, DocFX article navigation, release validation, API compatibility / SemVer guidance, release notes, release readiness guidance, and Source Link validation defaults for the `2.1.0` package family.
* Replaced stale alpha-era wording in current policy-evaluator documentation with stable package-family wording.

### Fixed

* Hardened in-memory governance outbox transition behavior so same-entry state transitions remain terminal and compare-and-swap style updates do not accidentally overwrite delivered or dead-lettered records.
* Consolidated repeated project-boundary disclaimers around the canonical Project Boundaries and Non-Claims guidance.
* Clarified release cadence and readiness guidance for patch, minor, and major release classification.
* Refreshed documentation branding/navigation alignment after the `2.0.2` package-icon correction.

### Validation

* Release-candidate validation is expected to pass through CI, Stable Release Validation, package metadata validation, template package smoke validation, external consumer smoke tests, stable package integration smoke tests, DocFX build, package SBOM generation, and artifact provenance handling before tagging.
* Version-consistency validation should pass for `2.1.0`, including `Directory.Build.props`, `CITATION.cff`, `.zenodo.json`, optional tag `v2.1.0`, and generated package filenames when package artifacts are supplied.
* After packages are published and visible on NuGet, Source Link repository commit metadata should be validated with:

```powershell
./scripts/Validate-Source-Link-commit-metadata.ps1 -Version 2.1.0
```

### Compatibility notes

* Existing stable `2.0.0`, `2.0.1`, and `2.0.2` consumers should be able to upgrade to `2.1.0` without required source-code changes for existing APIs.
* `2.1.0` is a minor release because it includes additive public APIs, options, developer-experience tooling, tests, and documentation alignment.
* `AssemblyVersion` remains `2.0.0.0` for the compatible stable `2.x` line.
* `FileVersion` should be updated to `2.1.0.0`.
* Package `Version` and `InformationalVersion` should be updated to `2.1.0`.
* Event Hubs, Purview, Azure-specific SDK adapters, Aspire runtime packages, robotics, immutable-storage, and additional provider packages remain outside the stable package contract unless separately reviewed and released.

## [2.0.2] - 2026-06-26

### Release summary

`2.0.2` is a compatible patch release for the stable `2.0.x` package family.

This release corrects the package-facing icon presentation issue discovered after `2.0.1`. The previous package icon asset could render incompletely in package-list and package-detail contexts. `2.0.2` preserves the `2.0.0` public package and namespace boundary while aligning release metadata and documentation for the corrected package presentation release.

### Fixed

* Corrected the package icon asset used for NuGet and repository/package presentation.
* Rebuilt `PACKAGE-ICON.png` from the source SVG so the icon renders as a complete image rather than an incomplete or partially rendered PNG.
* Preserved bounded project language around Accountable Systems Infrastructure, host-owned execution, package-signing status, and non-claims.

### Changed

* Promoted central package version metadata from `2.0.1` to `2.0.2` while preserving `AssemblyVersion` as `2.0.0.0` for the compatible `2.x` line.
* Updated `FileVersion` to `2.0.2.0`.
* Updated `CITATION.cff` and `.zenodo.json` for the `2.0.2` release.
* Updated README, documentation home, article index, table of contents, release validation, API compatibility / SemVer guidance, release notes, release readiness guidance, and Source Link validation defaults for the `2.0.2` package family.

### Validation

* Release-candidate validation is expected to pass through CI, Stable Release Validation, package metadata validation, template package smoke validation, external consumer smoke tests, stable package integration smoke tests, DocFX build, package SBOM generation, and artifact provenance handling before tagging.
* Version-consistency validation should pass for `2.0.2`, including `Directory.Build.props`, `CITATION.cff`, `.zenodo.json`, optional tag `v2.0.2`, and generated package filenames when package artifacts are supplied.
* Package icon validation should confirm that `PACKAGE-ICON.png` is included in generated `.nupkg` artifacts and renders correctly in package-list and package-detail contexts.
* After packages are published and visible on NuGet, Source Link repository commit metadata should be validated with:

```powershell
./scripts/Validate-Source-Link-commit-metadata.ps1 -Version 2.0.2
```

### Compatibility notes

* Existing stable `2.0.0` and `2.0.1` consumers should be able to upgrade to `2.0.2` without required source-code changes.
* `2.0.2` is a patch release focused on package/repository icon presentation metadata, release metadata, documentation alignment, and validation guidance.
* `AssemblyVersion` remains `2.0.0.0` for the compatible stable `2.x` line.
* `FileVersion` should be updated to `2.0.2.0`.
* Package `Version` and `InformationalVersion` should be updated to `2.0.2`.
* Event Hubs, Purview, Azure-specific SDK adapters, Aspire runtime packages, robotics, immutable-storage, and additional provider packages remain outside the stable package contract unless separately reviewed and released.

## [2.0.1] - 2026-06-26

### Release summary

`2.0.1` is a compatible patch release for the stable `2.0.x` package family.

This release preserves the `2.0.0` public package and namespace boundary while tightening post-`2.0.0` documentation alignment, release-path SBOM/provenance handling, repository/package icon metadata, and release-facing version metadata. No runtime behavior changes or breaking public API changes are intended.

`AssemblyVersion` remains fixed at `2.0.0.0` for the compatible stable `2.x` line. Package `Version`, `FileVersion`, and `InformationalVersion` move to `2.0.1`.

### Added

* Added package-level SBOM generation for produced `.nupkg` artifacts, including SPDX JSON output and an SBOM manifest.
* Added package and SBOM artifact provenance attestation steps where GitHub artifact attestations are available for the workflow event.
* Added refreshed text-free repository/package icon assets for README, DocFX, favicon, and NuGet package metadata.
* Added `2.0.1` release notes and a dedicated `2.0.1` release readiness record.

### Changed

* Promoted central package version metadata from `2.0.0` to `2.0.1` while preserving `AssemblyVersion` as `2.0.0.0` for the compatible `2.x` line.
* Updated `FileVersion` to `2.0.1.0`.
* Updated `CITATION.cff` and `.zenodo.json` for the `2.0.1` release.
* Updated README, documentation home, article index, table of contents, release validation, API compatibility / SemVer guidance, Source Link validation defaults, and release-readiness guidance for the `2.0.1` package family.
* Updated stable release workflows and release validation guidance to include package SBOM generation and package/SBOM provenance artifact handling.
* Refreshed post-`2.0.0` documentation currency while keeping host-owned production boundaries explicit.

### Fixed

* Corrected stale post-`2.0.0` references in current documentation navigation and release-validation guidance.
* Replaced the previous repository/package branding assets with a small-size-friendly governance spine icon for README, documentation, favicon, and package metadata contexts.
* Preserved bounded project language around Accountable Systems Infrastructure, host-owned execution, package-signing status, and non-claims.

### Validation

* Release-candidate validation is expected to pass through CI, Stable Release Validation, package metadata validation, template package smoke validation, external consumer smoke tests, stable package integration smoke tests, DocFX build, package SBOM generation, and artifact provenance handling before tagging.
* Version-consistency validation should pass for `2.0.1`, including `Directory.Build.props`, `CITATION.cff`, `.zenodo.json`, optional tag `v2.0.1`, and generated package filenames when package artifacts are supplied.
* After packages are published and visible on NuGet, Source Link repository commit metadata should be validated with:

```powershell
./scripts/Validate-Source-Link-commit-metadata.ps1 -Version 2.0.1
```

### Compatibility notes

* Existing stable `2.0.0` consumers should be able to upgrade to `2.0.1` without required source-code changes.
* `2.0.1` is a patch release focused on release readiness, documentation alignment, package SBOM/provenance hardening, repository/package branding, and metadata updates.
* `AssemblyVersion` remains `2.0.0.0` for the compatible stable `2.x` line.
* `FileVersion` should be updated to `2.0.1.0`.
* Package `Version` and `InformationalVersion` should be updated to `2.0.1`.
* Event Hubs, Purview, Azure-specific SDK adapters, Aspire runtime packages, robotics, immutable-storage, and additional provider packages remain outside the stable package contract unless separately reviewed and released.

## [2.0.0] - 2026-06-24

### Breaking Changes

* Renamed NuGet package IDs from `CDCavell.AsiBackbone.*` to `AsiBackbone.*`.
* Renamed public namespaces from `CDCavell.AsiBackbone.*` to `AsiBackbone.*`.
* Consumers must update package references and `using` statements when migrating from the 1.x package line.

### Changed

* Updated project/package identity to align the public NuGet package names with the simplified `AsiBackbone.*` namespace.
* Updated source namespaces, project references, and documentation references to use the new `AsiBackbone.*` naming convention.
* Prepared the package family for the new 2.x release line.

### Migration Notes

Replace package references such as:

```xml
<PackageReference Include="CDCavell.AsiBackbone.Core" Version="1.x.x" />
```

with:

```xml
<PackageReference Include="AsiBackbone.Core" Version="2.0.0" />
```

Replace namespace imports such as:

```csharp
using CDCavell.AsiBackbone.Core;
```

with:

```csharp
using AsiBackbone.Core;
```

### Notes

The previous `CDCavell.AsiBackbone.*` packages should be treated as the 1.x package line. The `AsiBackbone.*` packages begin the 2.x package line and represent the preferred package identity going forward.

## [1.2.1] - 2026-06-24

### Release summary

`1.2.1` is a compatible patch release for the stable `1.2.x` package family.

This release preserves the `1.2.0` package/API boundary while hardening release metadata, Source Link repository-commit metadata, package-signing wording, workflow hygiene, documentation alignment, and release-validation guidance. No breaking public API changes are intended.

`AssemblyVersion` remains fixed at `1.0.0.0` for the compatible stable `1.x` line. Package `Version`, `FileVersion`, and `InformationalVersion` move to `1.2.1`.

### Added

* Added Source Link metadata support across package projects and samples so generated packages can include repository commit metadata when built with Source Link enabled.
* Added `scripts/Validate-Source-Link-commit-metadata.ps1` for post-publish validation of NuGet repository metadata and Source Link commit metadata.
* Added `1.2.1` release notes and a dedicated `1.2.1` release readiness record.
* Added explicit .NET Foundation Code of Conduct alignment wording.

### Changed

* Promoted central package version metadata from `1.2.0` to `1.2.1` while preserving `AssemblyVersion` as `1.0.0.0` for the compatible `1.x` line.
* Updated `CITATION.cff` and `.zenodo.json` for the `1.2.1` release.
* Updated README, documentation home, article index, table of contents, release validation, API compatibility / SemVer guidance, template package documentation, and quality posture for the `1.2.1` package family.
* Updated package-signing wording to clarify that current NuGet packages are not signed release artifacts from the project maintainer.
* Updated the Source Link validation script default package version to `1.2.1`.
* Refreshed GitHub Actions checkout usage to `actions/checkout` `v7.0.0`.
* Normalized GitHub workflow YAML files to LF line endings to prevent repeated local modification noise after checkout or hard reset.

### Fixed

* Hardened release-validation documentation so generated NuGet metadata and post-publish Source Link metadata checks are called out explicitly.
* Clarified `1.2.1` as a patch release on the `1.2.0` minor-release boundary rather than a new package/API expansion.
* Preserved bounded project language around Accountable Systems Infrastructure, host-owned execution, package-signing status, and non-claims.

### Validation

* Release-candidate validation is expected to pass through CI, Stable Release Validation, package metadata validation, template package smoke validation, external consumer smoke tests, stable package integration smoke tests, and DocFX build before tagging.
* Version-consistency validation should pass for `1.2.1`, including `Directory.Build.props`, `CITATION.cff`, `.zenodo.json`, optional tag `v1.2.1`, and generated package filenames when package artifacts are supplied.
* After packages are published and visible on NuGet, Source Link repository commit metadata should be validated with:

```powershell
./scripts/Validate-Source-Link-commit-metadata.ps1 -Version 1.2.1
```

### Compatibility notes

* Existing stable `1.2.0` consumers should be able to upgrade to `1.2.1` without required source-code changes.
* `1.2.1` is a patch release focused on release readiness, package metadata, Source Link validation, workflow hygiene, documentation, and implementation hardening.
* `AssemblyVersion` remains `1.0.0.0` for the compatible stable `1.x` line.
* `FileVersion` should be updated to `1.2.1.0`.
* Package `Version` and `InformationalVersion` should be updated to `1.2.1`.
* Event Hubs, Purview, Azure-specific SDK adapters, robotics, immutable-storage, and additional provider packages remain outside the stable package contract unless separately reviewed and released.

## [1.2.0] - 2026-06-20

### Release summary

`1.2.0` is a compatible minor release for the stable `1.x` package family.

This release promotes post-`1.1.x` adoption, diagnostics, testing, templates, samples, documentation alignment, and project-governance work into the current stable release line. No breaking public API changes are intended.

`AssemblyVersion` remains fixed at `1.0.0.0` for the compatible stable `1.x` line. Package `Version`, `FileVersion`, and `InformationalVersion` move to `1.2.0`.

### Added

* Added `AsiBackbone.DependencyInjection` with an explicit `AddAsiBackbone(...)` builder facade for host-selected provider registration.
* Added `AsiBackbone.Testing` as a test-only package for deterministic endpoint-governance harnesses, policy-result shaping, in-memory inspection, and no-signature signing seams.
* Added `AsiBackbone.Templates` with `dotnet new asibackbone-webapi` scaffolding for governed ASP.NET Core hosts.
* Added opt-in ASP.NET Core endpoint-governance development diagnostics gated by explicit configuration and development-environment checks.
* Added a sample-first .NET Aspire AppHost path without introducing an Aspire runtime package.
* Added reference-deployment evidence for the Plain ASP.NET Core host sample.
* Added visual governance flow diagrams for intent-to-execution, policy evaluation, acknowledgment, capability tokens, and durable outbox/emission.
* Added `1.2.0` release notes and a `1.2.0` release readiness record.
* Added project governance and contribution documentation, including code of conduct and governance process documentation.

### Changed

* Promoted central package version metadata from `1.1.1` to `1.2.0` while preserving `AssemblyVersion` as `1.0.0.0` for the compatible `1.x` line.
* Updated README, documentation home, article index, table of contents, release validation, API compatibility, citation metadata, and Zenodo metadata for the `1.2.0` package family.
* Clarified that `1.2.0` is a minor release because it includes additive public/package surfaces and developer-experience tooling.
* Improved implementation-first documentation, search/navigation guidance, release-readiness guidance, and package-family wording.
* Clarified that Aspire remains a sample path, not a runtime package boundary.

### Fixed

* Fixed DocFX/Mermaid rendering for the Dynamic Liability Handshake diagram.
* Fixed the documentation workflow Core coverage input path so Core branch coverage report generation consumes the docs workflow test output.
* Corrected documentation evaluation findings around package-family listings, glossary wording, and SemVer expectations.

### Validation

* Release-candidate validation is expected to pass through CI, Stable Release Validation, package metadata validation, template package smoke validation, external consumer smoke tests, stable package integration smoke tests, and DocFX build before tagging.
* Version-consistency validation should pass for `1.2.0`, including `Directory.Build.props`, `CITATION.cff`, `.zenodo.json`, optional tag `v1.2.0`, and generated package filenames when package artifacts are supplied.

### Compatibility notes

* Existing stable `1.x` consumers should be able to upgrade to `1.2.0` without required source-code changes for existing APIs.
* `1.2.0` is a minor release because it includes additive public APIs, packages, diagnostics, samples, templates, and documentation alignment.
* `AssemblyVersion` remains `1.0.0.0` for the compatible stable `1.x` line.
* `FileVersion` should be updated to `1.2.0.0`.
* Package `Version` and `InformationalVersion` should be updated to `1.2.0`.
* Event Hubs, Purview, Azure-specific SDK adapters, Aspire runtime packages, robotics, immutable-storage, and additional provider packages remain outside the stable package contract unless separately reviewed and released.

## [1.1.1] - 2026-06-20

### Release summary

`1.1.1` is a compatible patch release for the stable `1.1.x` package family.

This release focuses on post-`1.1.0` hardening, documentation clarity, endpoint-governance safety, telemetry bounds, allocation reduction, coverage enforcement, and test expansion. No breaking public API changes are intended.

`AssemblyVersion` remains fixed at `1.0.0.0` for the compatible stable `1.x` line. Package `Version`, `FileVersion`, and `InformationalVersion` move to `1.1.1`.

### Added

* Added optional ASP.NET Core endpoint-governance strict mode through `RequireGovernanceMetadata`.
* Added explicit public/excluded endpoint metadata so hosts can allow known public endpoints when strict endpoint-governance mode is enabled.
* Added `AllowMissingGovernanceMetadataAttribute` for explicit host-owned endpoint exclusions.
* Added Core-only branch coverage enforcement with a stricter branch coverage expectation for `AsiBackbone.Core`.
* Added focused test coverage for endpoint governance route-builder behavior.
* Added additional branch and behavior tests for capability grants, signing and verification, canonical payloads, governance emission, outbox behavior, DLP/classification policy, audit integrity, and operation/decision results.
* Added documentation for progressive adoption, API-gating, host-owned execution, DLP/classification scanner seams, safe audit/telemetry data, outbox reliability, outbox concurrency, and terminology mapping.

### Changed

* Clarified stable `1.x` API compatibility and semantic versioning guidance.
* Clarified that `1.1.1` is a patch release that preserves the stable `1.x` binary identity by keeping `AssemblyVersion` at `1.0.0.0`.
* Reorganized documentation navigation to emphasize current stable usage, package-selection guidance, provider boundaries, quality reports, and historical records.
* Reframed alpha-era documents as historical records rather than current release guidance.
* Reconciled production wording around signing, verification, and tamper-evidence boundaries.
* Clarified design-only provider documentation boundaries for Event Hubs, Purview, Azure-specific adapters, robotics, immutable-storage, and future provider packages.
* Updated quality documentation to distinguish repository-wide line coverage, Core-only branch coverage, and targeted mutation analysis.
* Updated release validation and readiness guidance so it can be reused for future stable `1.x` patch and minor releases.

### Fixed

* Bounded normalized `GovernanceDecision` correlation and trace identifiers to deterministic 256-character maximums.
* Preserved existing blank-to-null telemetry identifier behavior while trimming and truncating overlong telemetry identifiers safely.
* Corrected stale namespace references from earlier capability-token documentation.
* Reduced ambiguity in API compatibility documentation around released stable provider packages versus future/design-only provider plans.
* Clarified that endpoint governance does not replace ASP.NET Core authentication, authorization, routing, middleware enforcement, persistence, UI, or execution controls.

### Performance

* Reduced default ASP.NET Core middleware 403 allocation pressure by using a cached, bodyless forbidden result by default.
* Added an opt-in forbidden-result factory so hosts can still return richer safe responses when desired.
* Reduced avoidable Core allocation overhead in reason handling for `GovernanceDecision`, `ConstraintEvaluationResult`, and `OperationResult`.

### Security and governance hardening

* Added optional fail-closed endpoint governance behavior for hosts that require every selected endpoint to carry explicit AsiBackbone governance metadata.
* Preserved existing default endpoint-governance behavior for backward compatibility.
* Reinforced host-owned execution boundaries.
* Clarified DLP/classification scanner integration boundaries and fail-open/fail-closed behavior by risk level.
* Replaced the vulnerable/deprecated SQLite native transitive restore path used by SQLite-backed sample and test projects.

### Compatibility notes

* Existing `1.1.0` consumers should be able to upgrade to `1.1.1` without required source-code changes.
* Endpoint-governance strict mode is opt-in.
* Event Hubs, Purview, Azure-specific SDK adapters, robotics, immutable-storage, and additional provider packages remain outside the stable package contract unless separately reviewed and released.

## [1.1.0] - 2026-06-16

### Added

* Added provider-neutral governance emission contracts and envelope/result/error primitives for downstream observability and governance projection.
* Added durable governance outbox and audit residue lifecycle surfaces so local accountability records can be preserved before provider emission is attempted.
* Added `AsiBackbone.OpenTelemetry` as the first concrete governance emission provider package for projecting governance envelopes into `ActivitySource` and `Meter` diagnostics.
* Added `AsiBackbone.Analyzers` as Roslyn analyzer safety rails for governance persistence and continuation flows.
* Added signing-ready receipt, canonical hashing/signing, and verification-policy seams while keeping Core provider-neutral.
* Added `AsiBackbone.Signing.LocalDevelopment` for local-development RSA signing and verification in tests, samples, and wiring proof paths.
* Added `AsiBackbone.Signing.ManagedKey` as a provider-neutral managed-key signing adapter boundary where the host supplies the actual managed-key client and operational policy.
* Added ASP.NET Core endpoint governance metadata and hosted outbox drain integration.

### Changed

* Promoted central package version metadata from `1.0.0` to `1.1.0` while preserving `AssemblyVersion` as `1.0.0.0` for the compatible `1.x` line.
* Updated release-facing README, citation metadata, Zenodo metadata, release notes, package validation anchors, and release guidance for the `1.1.0` package family.
* Expanded package validation to include Analyzers, OpenTelemetry, Signing.LocalDevelopment, and Signing.ManagedKey package artifacts.
* Clarified that OpenTelemetry is a provider projection path and that Azure Monitor remains host-configured through the host OpenTelemetry pipeline.
* Clarified signing language so provider signing is described as one part of an operational trust model, not production tamper-evidence or non-repudiation by itself.

### Validation

* Version-consistency validation is expected to pass for `1.1.0`, including `Directory.Build.props`, `CITATION.cff`, `.zenodo.json`, tag version checks, and generated package filenames when package artifacts are supplied.
* NuGet metadata validation now expects the `1.1.0` stable package-family README wording and all eight package artifacts.
* Release validation and package publish workflows should restore, build, format-check, test, build DocFX, pack packages, validate package metadata, and run package smoke checks before publication.

### Boundary Notes

* `1.1.0` remains Accountable Systems Infrastructure and governance spine infrastructure, not an artificial superintelligence implementation, AI model host, robot controller, legal/compliance guarantee, or production tamper-evident ledger provider.
* Event Hubs, Purview, Azure-specific SDK adapters, robotics/physical execution, immutable storage, and external anchoring remain outside the `1.1.0` stable package boundary unless separately released as stable packages.
* The managed-key signing adapter does not ship live Azure Key Vault, Managed HSM, cloud KMS, HSM, certificate-store, or credential-provider implementation by default.

## [1.0.0] - 2026-06-14

### Added

* Finalized the first stable package-family release boundary for `AsiBackbone.Core`, `AsiBackbone.Storage.InMemory`, `AsiBackbone.EntityFrameworkCore`, and `AsiBackbone.AspNetCore`.
* Added release-ready metadata alignment across `Directory.Build.props`, `CITATION.cff`, `.zenodo.json`, release notes, and version-consistency validation.
* Added schema-version stamping for durable or exported governance artifacts that require stable migration anchors.
* Added stable package integration and external consumer smoke-test coverage to validate consumer-style package usage before publication.
* Added generated `.nupkg` metadata validation for package IDs, descriptions, tags, license metadata, project URL, repository URL, and packaged README files.

### Changed

* Promoted package version metadata from `0.4.0-alpha.3` to `1.0.0` without a preview suffix.
* Updated citation and Zenodo metadata to describe the `1.0.0` release consistently.
* Updated documentation that described the package family as alpha so current release-facing pages describe the stable package line instead.
* Updated NuGet package descriptions and tags to use bounded Accountable Systems Infrastructure wording and package-specific stable roles.

### Validation

* Version-consistency validation now checks central MSBuild version metadata, package project metadata, `CITATION.cff`, `.zenodo.json`, optional release tag metadata, and generated package names when package artifacts are supplied.
* NuGet metadata validation now inspects generated package artifacts before stable release validation and package publication continue.
* Release notes, schema-version guidance, API compatibility expectations, privacy/signing boundaries, and known limitations are documented for the `1.0.0` release path.

### Boundary Notes

* `1.0.0` remains Accountable Systems Infrastructure and governance spine infrastructure, not an artificial superintelligence implementation, AI model host, robot controller, legal/compliance guarantee, or tamper-evident ledger provider.
* Future signing, gateway, cloud observability, and robotics/provider packages remain outside the stable `1.0.0` contract unless separately released as stable.

## [0.4.0-alpha.3] - 2026-06-13

### Added

* Added an external consumer smoke-test workflow for package ergonomics validation.
* Added `eng/smoke-tests/external-consumer-smoke.sh` to pack local package artifacts, generate a clean temporary xUnit consumer project, install AsiBackbone packages from a local NuGet source, and run HTTP-based smoke assertions.
* Added external consumer validation for:

  * Core + ASP.NET Core adapter registration through `AddAsiBackboneAspNetCore()`.
  * host-owned `DbContext` integration for the EF Core audit ledger path.
  * in-memory audit storage for minimal non-durable hosts.
  * allow, deny, and acknowledgment-required HTTP decision flows.
* Added external consumer smoke-test documentation under Quality Reports.
* Added the external consumer smoke test to quality documentation navigation.
* Added focused Core mutation-survivor triage documentation covering evaluator, decision, audit, and handshake behavior.
* Added mutation-focused Core tests for:

  * deny-wins evaluator composition and reason aggregation.
  * warning-only evaluator composition.
  * full constraint-result visibility to decision policy.
  * cancellation between evaluator constraints.
  * non-allow governance decision factory propagation.
  * read-only decision reason snapshots.
  * audit residue trace, policy, metadata, and actor propagation.
  * liability handshake request and acknowledgment boundary behavior.
* Added governance tool comparison documentation comparing Azure Policy, Open Policy Agent, Microsoft Agent Governance Toolkit, and AsiBackbone as complementary governance layers.

### Changed

* Updated quality documentation to include external consumer smoke-test guidance.
* Updated quality documentation to link Core test triage from the Quality Reports index.
* Updated the external consumer smoke-test workflow to run on pull requests, pushes to `main`, and manual dispatch.
* Updated the external consumer smoke-test script to run the generated consumer project outside the repository tree, preventing inheritance of repository Central Package Management settings.
* Updated the external consumer smoke-test script to normalize package output paths before use.
* Updated PR validation expectations to include the external consumer package smoke test as a required confidence check.

### Fixed

* Fixed CI formatting failures in Core mutation-focused test files.
* Fixed external consumer smoke-test path resolution so generated project paths remain valid after directory changes.
* Fixed external consumer smoke-test package installation failures caused by generated projects inheriting repository `Directory.Packages.props` settings.

### Validation

* Confirmed the Release test suite passes with 385 tests, 0 failed, and 0 skipped after formatting cleanup.
* Added package-shaped validation that verifies a clean consumer-style host can wire AsiBackbone packages without project references.
* Verified the smoke-test design exercises allow, deny, and acknowledgment-required flows through HTTP.
* Verified host-owned persistence boundaries remain explicit for the EF Core ledger path.

### Boundary Notes

* The external consumer smoke test is a package-consumer ergonomics check, not a production host template.
* The generated smoke project intentionally avoids repository project references.
* EF Core persistence remains host-owned: the host supplies the `DbContext`, provider, connection string, schema lifecycle, and migration strategy.
* In-memory audit storage remains non-durable and intended only for tests, samples, and local validation.
* AsiBackbone remains Accountable Systems Infrastructure and governance spine infrastructure, not an intelligence engine, AI model host, or artificial superintelligence implementation.

## [0.4.0-alpha.2] - 2026-06-12

### Added

* Added Stryker.NET as a local .NET tool for mutation-analysis validation.
* Added an initial Core test-project Stryker configuration for evaluator and policy-pipeline mutation testing.
* Added an ASP.NET Core test-project Stryker configuration for acknowledgment challenge mutation testing.
* Added mutation-focused ASP.NET Core acknowledgment challenge tests covering safe-default challenge shaping and response conversion.
* Added a Quality Reports landing page for coverage and mutation-analysis reports.
* Added Quality to the DocFX top navigation.

### Changed

* Updated the documentation publishing workflow to generate and publish the Core mutation report alongside the existing coverage report.
* Updated the release/manual quality workflow to generate separate Core and ASP.NET Core mutation reports.
* Updated DocFX content configuration so the Quality Reports landing page is included in the documentation site.

### Documentation

* Clarified that ASI means **Accountable Systems Infrastructure** within the AsiBackbone software project.
* Updated the README, documentation index, Getting Started guide, Why AsiBackbone article, and Core domain language article to frame AsiBackbone as governance infrastructure rather than artificial superintelligence.
* Added Accountable Systems Infrastructure to the core domain language and alignment guidance.

### Boundary Notes

* Reinforced that AsiBackbone does not implement artificial superintelligence, host or train AI models, control robots, or prove the Eden/Backbone framework.
* Clarified that broader Eden/Backbone concepts may inspire the package while implementation claims remain limited to practical software governance.

## [0.4.0-alpha.1] - 2026-06-11

### Samples and Host Validation

### Added

* Added `samples/PlainAspNetCoreHost` as the canonical in-repository ASP.NET Core validation sample.
* Added a plain ASP.NET Core sample project demonstrating:

  * `AddAsiBackboneAspNetCore()` registration.
  * host-defined constraint evaluation.
  * host-defined decision policy behavior.
  * acknowledgment-required decision flow.
  * in-memory audit residue capture.
  * EF Core audit ledger persistence through a host-owned `DbContext`.
  * SQLite-based local validation.
* Added sample documentation for the plain ASP.NET Core host.
* Added DocFX article for the plain ASP.NET Core host sample.
* Added DocFX article documenting `NetCoreApplicationTemplate` as an optional external local validation host.
* Added package-reference and local project-reference guidance for validating AsiBackbone against a `NetCoreApplicationTemplate`-generated host.
* Added host-owned EF Core integration guidance showing `ApplyAsiBackboneConfigurations()`.
* Added temporary validation endpoint sketch for external host validation.
* Added targeted branch coverage tests for:

  * ASP.NET Core options.
  * request correlation resolution.
  * acknowledgment challenge handling.
  * EF Core audit ledger edge paths.

### Changed

* Updated documentation navigation to include sample and host-validation guidance.
* Updated README links to reference the new sample and host-validation documentation.
* Clarified that the plain ASP.NET Core host sample is the canonical in-repository validation baseline.
* Clarified that `NetCoreApplicationTemplate` is a preferred external validation host, not a required dependency or parent framework.

### Validation

* Confirmed the solution builds successfully in Release configuration.
* Confirmed the full test suite passes in Release configuration.
* Regenerated local coverage after targeted branch coverage additions.

### Boundary Notes

* No AsiBackbone project references `NetCoreApplicationTemplate`.
* No in-repository `NetCoreApplicationTemplate` sample was added.
* `NetCoreApplicationTemplate` remains optional and external.
* AsiBackbone remains governance infrastructure, not an intelligence engine, AI model host, or ASI implementation.

## [0.3.0-alpha.1] - 2026-06-11

### Added

* Added the initial `AsiBackbone.AspNetCore` alpha integration package.
* Added ASP.NET Core service registration extensions through `AddAsiBackboneAspNetCore(...)`.
* Added configurable ASP.NET Core integration options with startup validation.
* Added an HTTP actor context adapter for resolving Core-compatible actor context from `HttpContext.User`.
* Added configurable claim mapping for actor identifiers, display names, and actor type.
* Added safe unauthenticated actor handling without throwing during normal request flow.
* Added ASP.NET Core request correlation support for resolving correlation identifiers, trace identifiers, and safe request metadata.
* Added audit enrichment helpers for creating Core audit residue from HTTP request correlation data.
* Added HTTP result mapping helpers for Core `GovernanceDecision` and `OperationResult` values.
* Added host-overridable HTTP result mapping options for allowed, warning, denied, deferred, acknowledgment-required, escalation-recommended, and failed operation outcomes.
* Added Problem Details-style responses for non-success governance and operation outcomes.
* Added safe default response behavior that preserves reason codes and correlation identifiers while hiding reason messages, trace identifiers, policy versions, and policy hashes unless explicitly enabled.
* Added ASP.NET Core acknowledgment challenge models and service support for Core `AcknowledgmentRequired` governance decisions.
* Added acknowledgment challenge response handling that round-trips accepted or rejected responses into Core `LiabilityHandshakeAcknowledgment` values.
* Added tests for service registration, actor context resolution, request correlation, audit enrichment, HTTP result mapping, and acknowledgment challenge handling.

### Documentation

* Added ASP.NET Core integration boundary documentation.
* Added ASP.NET Core package README guidance for service registration, request correlation, audit enrichment, HTTP result mapping, and acknowledgment challenge usage.
* Documented the package as a thin web-host adapter around Core governance primitives.
* Documented that hosts remain responsible for authentication, authorization, persistence, routing, UI rendering, endpoint exposure, and operational execution.

### Boundaries

* The ASP.NET Core package keeps Core framework-neutral and free of ASP.NET Core dependencies.
* The ASP.NET Core package does not register EF Core, persistence stores, authentication handlers, MVC, Razor Pages, Minimal API endpoints, middleware enforcement, policy evaluators, or NetCoreApplicationTemplate dependencies by default.
* HTTP result mapping and acknowledgment challenge helpers are explicit host adapters and do not enforce decisions automatically.
* Hosts choose how to render, store, protect, and round-trip acknowledgment challenge state.

### Notes

* This alpha release establishes the first web-host integration layer for the AsiBackbone package family.
* The implementation is intentionally adapter-focused: it translates ASP.NET Core request context into Core governance language and translates Core outcomes into HTTP-friendly shapes when explicitly used by the host.

## [0.2.0-alpha.1] - 2026-06-10

### Added

* Added EF Core `ModelBuilder` extension support for host-owned persistence integration.
* Added `ApplyAsiBackboneConfigurations(this ModelBuilder modelBuilder)` for applying AsiBackbone EF Core model contributions from a consuming application's `DbContext`.
* Added tests proving the extension can be called from a host-owned `DbContext`.
* Added argument validation for null `ModelBuilder` usage.
* Added provider-neutral EF Core persistence entities and configurations for audit ledger records, reason codes, metadata, handshake requests, and handshake acknowledgments.
* Added an EF Core-backed audit ledger store for append-oriented accountability persistence through a host-owned `DbContext`.
* Added EF Core tests proving host-owned DbContext integration, model metadata, keys, relationships, indexes, enum conversion, and basic persistence behavior.
* Added SQLite-backed EF Core integration tests proving relational schema creation, persistence/readback, and query behavior without package-owned migrations.
* Added EF Core host ownership and migration guidance documentation.
* Added package-specific README files for the EF Core and in-memory storage packages.

### Fixed

* Updated EF Core documentation samples to show host applications calling the extension from `OnModelCreating`.
* Aligned EF Core documentation with the implemented `AsiBackbone.EntityFrameworkCore` package name.
* Normalized EF Core configuration folder and file paths.
* Updated the root README to describe the current 0.2 persistence package status.
* Cleared the EF Core change tracker after audit ledger append failures so failed append entities do not remain tracked in the host-owned context.

### Notes

* The EF Core integration preserves host ownership of the `DbContext`, database provider, connection string, migrations, deployment process, and schema lifecycle.
* AsiBackbone contributes model configuration; the consuming application remains the persistence composition root.
* Wired the configurations through the existing `ApplyAsiBackboneConfigurations` `ModelBuilder` extension.
* The in-memory storage package remains non-durable and intended only for tests, samples, and local validation hosts.

## [0.1.0-alpha.2] - 2026-06-09

### Added

* Added a host-neutral Core policy evaluator contract and default policy evaluator implementation.
* Added a decision policy extension point for raising composed decisions to deferred, acknowledgment-required, or escalation-recommended outcomes.
* Added an audit sink contract for writing audit residue without requiring a database or web host.
* Added an in-memory audit ledger project for local validation, samples, and tests.
* Added branch-focused unit tests for `AuditLedgerRecord.FromResidue`.
* Added branch-focused unit tests for `DefaultAsiBackbonePolicyEvaluator<TContext>`.
* Added end-to-end policy evaluator tests covering allow, deny, warning, acknowledgment-required, escalation-recommended, deferred, and not-applicable constraint scenarios.
* Added policy evaluator pipeline documentation with a minimal in-memory usage example.

### Fixed

* Aligned policy evaluator tests with the intended constraint-versus-decision policy boundary.
* Preserved elevated-risk warnings as constraint-layer results instead of replacing them in the decision policy layer.
* Updated test expectations to match current `AsiBackbone` assembly casing.
* Added explicit switch handling for low-risk and elevated-risk document policy scenarios.

### Boundaries

* The evaluator remains framework-neutral and does not depend on ASP.NET Core, Entity Framework Core, robotics packages, database providers, or AI model hosting.
* The in-memory ledger is non-durable and intended only for tests, samples, and local validation hosts.

## [0.1.0-alpha.1] - 2026-06-04

### Added

* Introduced the initial `AsiBackbone.Core` alpha package boundary.
* Added framework-neutral domain primitives for governance-oriented decision flow.
* Added actor context primitives for describing who or what is requesting an operation.
* Added entity identity and optimistic-concurrency abstractions.
* Added operation result primitives for package execution outcomes.
* Added reason code primitives for explainable result and decision handling.
* Added constraint evaluation primitives for allow, deny, warning, and not-applicable outcomes.
* Added governance decision primitives for allowed, warning, denied, deferred, acknowledgment-required, and escalation-recommended outcomes.
* Added audit residue primitives for capturing decision traces, reason codes, policy version/hash, correlation data, timestamps, actor data, and metadata.
* Added persistent audit ledger record shape and framework-neutral storage contract.
* Added liability/responsibility handshake primitives for acknowledgment before consequential execution.
* Added capability-token abstractions for scoped, time-bound, traceable permission grants.
* Added assembly marker support for discovery-friendly package references.
* Added XML documentation coverage for public Core types and members.
* Added unit tests for introduced Core primitives.

### Documentation

* Added README documentation describing AsiBackbone as a governance spine rather than an intelligence engine.
* Added Core domain language documentation for the initial alpha boundary.
* Added package boundary documentation clarifying what belongs in Core versus future integration packages.
* Added EF Core integration boundary documentation for future host-owned persistence support.
* Added alpha readiness review documentation.

### Boundaries

* Core does not implement artificial superintelligence.
* Core does not host, train, or run AI models.
* Core does not prove the ASI Backbone concept or the Eden Hypothesis.
* Core does not depend on ASP.NET Core, Entity Framework Core, NetCoreApplicationTemplate, robotics packages, or AI model dependencies.
* Core does not provide middleware, endpoint mapping, database storage, signing implementation, robotics control, or provider-specific persistence behavior.

### Notes

* This alpha release establishes the foundational language and primitives for the AsiBackbone package family.
* Future packages may provide ASP.NET Core integration, EF Core persistence integration, in-memory storage, signing support, samples, and later gateway or robotics examples.
