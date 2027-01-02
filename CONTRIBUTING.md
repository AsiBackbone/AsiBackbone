# Contributing to AsiBackbone

Thank you for helping improve AsiBackbone.

Accountable Systems Infrastructure Backbone (AsiBackbone) is a .NET package family for governance-oriented decision flow. Contributions should keep the project grounded as practical governance infrastructure.

## Contribution and Pull Request Policy

AsiBackbone projects use a controlled-contribution model to preserve architectural consistency, security boundaries, and sustainable maintainer review capacity. Public source code remains available under each repository's applicable license; pull request permissions govern contributions to the official repository, not independent forks or use of the licensed work.

- **Start with a proposal.** Open an issue for a reproducible defect or a focused improvement. For larger features or architectural changes, use [organization Discussions](https://github.com/orgs/AsiBackbone/discussions) before undertaking substantial implementation. Follow the repository's security policy for vulnerabilities; do not disclose sensitive details publicly.
- **Explain the change.** Include the problem, intended outcome, affected components, relevant compatibility and security considerations, and a proposed validation approach. A concise proposal is sufficient for minor documentation defects.
- **Maintainer review comes first.** Maintainers evaluate scope, project direction, technical risk, compatibility, testing requirements, and available review capacity. Acknowledgment of an issue or proposal does not constitute approval to implement or a commitment to review within a specific timeframe.
- **Contribution is by agreement.** When a proposal is accepted, maintainers may invite implementation through an appropriate mechanism, such as a patch, a focused pull request where permitted, or time-limited collaborator access. Acceptance of a proposal does not automatically confer repository write access.
- **Integration remains controlled.** Contributions are subject to the affected repository's existing testing, review, licensing, and governance requirements. Maintainers retain final integration and release authority.

Some repositories restrict pull request creation to authorized collaborators. These restrictions do not prevent independent forks or modifications permitted by the applicable license. Unsolicited changes developed without prior agreement may not be reviewed or accepted. Public issues and discussions remain the preferred starting point for outside participation.

## Contribution goals

Contributions should preserve the stable package direction:

- keep `AsiBackbone.Core` framework-neutral;
- keep host ownership explicit;
- keep package boundaries clear;
- avoid hidden infrastructure assumptions;
- document public behavior before presenting it as stable;
- preserve the documented implicit-usings posture unless a project-specific change improves package-boundary reviewability;
- avoid overclaiming around signing, tamper-evidence, privacy, compliance, AI, or physical execution.

## Documentation ownership

Before adding or substantially expanding documentation, decide which repository owns the subject:

- Put organization-level concepts, architecture education, terminology lineage, tutorials, comparisons, tradeoffs, labs, and general governed-execution teaching in [AsiBackbone/Learning](https://github.com/AsiBackbone/Learning). The published educational site is [AsiBackbone Learning](https://asibackbone.github.io/Learning/).
- Keep package installation/configuration, public API/type behavior, compile-ready package examples, runtime semantics, integration boundaries, security/cryptographic implementation posture, provider operations, compatibility, releases, consumer verification, and maintainer evidence in this repository.
- When a page mixes both concerns, keep the concrete AsiBackbone implementation/API material here and link to Learning for the broader architectural explanation instead of maintaining duplicate educational narratives.

Learning is the educational source of truth; it does not override AsiBackbone package, API, configuration, or runtime behavior. See [Documentation Ownership](docs/articles/documentation-ownership.md) for the canonical matrix and routing rule.

### Documentation URL continuity and link guardrails

When educational authority moves from this repository to Learning:

- preserve the established AsiBackbone documentation URL when practical;
- replace the old page with a concise transition/product-boundary page rather than silently deleting it;
- name the canonical Learning destination explicitly;
- retain useful product/API/runtime links on the preserved page;
- link Learning back to concrete AsiBackbone implementation or API pages, not back to a transition page in a way that creates a redirect loop.

Critical cross-repository routes are tracked in `eng/docs/cross-repository-links.json`. After building DocFX, validate the transition pages, published Learning destinations, current product/API/release destinations, and selected Learning-to-AsiBackbone links with:

```powershell
./scripts/Validate-DocumentationLinks.ps1
```

If a release changes the current release-note or consumer-verification URL, update the link manifest in the same pull request. The entries marked with `currentReleaseDocument` must name the pages for `publication.latestPublishedVersion` in `eng/documentation-release-claims.json`, including the version in each published destination label; the validator fails when they lag that version or when the local and published current destinations disagree.

The `Documentation Link Validation` workflow (`.github/workflows/link-validation.yml`) adds a full-site crawl to those focused checks. On pull requests and pushes that change `docs/`, `scripts/Ensure-PublishedHtmlMetadata.ps1`, `lychee.toml`, or the DocFX tool version, it builds the site, applies the published-HTML metadata step, and runs [Lychee](https://lychee.cli.rs/) over every generated page, checking links between pages and external HTTP(S) links. Absolute links to this site and to this repository's `blob/main` or `tree/main` files resolve against the build and checkout under test, and so do the "View Source" and edit links DocFX generates for the checked-out ref, so every source link must name a file that exists. A weekly scheduled run repeats the crawl to catch external link rot. Lychee retries transient failures, and pull-request and push runs also accept HTTP 503, but HTTP 429 and any other persistent failure fail the run. To run the internal-link part of the crawl locally after building DocFX, install Lychee and run:

```bash
lychee --config lychee.toml --offline './docs/_site/**/*.html'
```

Omit `--offline` to check external links as well.

## Local setup

Install:

- .NET SDK supported by the repository;
- Git;
- a code editor such as Visual Studio, Visual Studio Code, or JetBrains Rider.

Restore local tools after cloning:

```bash
dotnet tool restore
```

## Build and test locally

Run the standard solution checks before opening a pull request:

```bash
dotnet restore AsiBackbone.slnx --locked-mode -p:Configuration=Release
dotnet build AsiBackbone.slnx --configuration Release --no-restore
dotnet test --solution AsiBackbone.slnx --configuration Release --no-build --no-restore
```

These commands intentionally use `Release`. The repository CI and stable release validation workflows also use the `Release` solution configuration for restore, build, test, formatting, package, documentation, and smoke-test validation. A `Debug` solution build is a local inner-loop or IDE convenience build only and is not evidence that the complete source/test surface was validated. The reviewed `Debug|*` solution exclusions and their rationale are documented in the [Developer Checklist](docs/articles/developer-checklist.md#solution-build-configurations).

When package-consumer behavior changes, also run the smoke tests when possible:

```bash
bash ./eng/smoke-tests/external-consumer-smoke.sh
bash ./eng/smoke-tests/stable-package-integration-smoke.sh
```

The smoke scripts pack local package artifacts, create temporary external consumer projects, install packages from the local NuGet output, and validate that package consumers can wire the implemented package family without repository project references.

## Dependency changes

Package versions are managed centrally in `Directory.Packages.props`, and every project commits a `packages.lock.json`. Central transitive pinning is deliberately disabled for this package family; the [Central Transitive Pinning Decision Record](docs/articles/central-transitive-pinning-decision.md) explains why. When you change dependencies:

- Add or change versions in `Directory.Packages.props`, never in project files. Run both restores because the documentation examples project is outside the solution.

  ```powershell
  dotnet restore AsiBackbone.slnx --force-evaluate
  dotnet restore samples/DocumentationExamples --force-evaluate
  ```

  Follow the Aspire AppHost sample README for its platform-specific lock files. Commit all changed lock files with the dependency update.
- Add a `PackageVersion` only for a package that some project references directly. A `PackageVersion` for a package no project references does nothing while pinning is disabled.
- To lift a vulnerable or outdated transitive package in a test, sample, benchmark, or tool, add an explicit `PackageReference` in the affected project only.
- A shipped package's declared dependencies are a consumer-facing contract. Adding, removing, or promoting a dependency of a project under `src` must update that package's reviewed dependencies in `scripts/Validate-NuGetPackageMetadata.ps1` and be described in the changelog's compatibility notes. Prefer raising an existing direct dependency over adding a new one to fix a transitive package.

## Testing expectations

Major new functionality and changes to existing behavior must include automated
tests covering the new or changed behavior.

Bug fixes should include a regression test when the failure can be reproduced
reliably. Changes affecting package-consumer behavior should also update or add
the applicable smoke tests.

When automated testing is genuinely impractical, the pull request must explain
why and describe the alternative validation performed.

## Documentation checks

Build the documentation site locally when documentation changes or public behavior changes:

```bash
dotnet tool restore
dotnet tool run docfx docs/docfx.json --warningsAsErrors --serve
```

CI and publishing build DocFX with `--warningsAsErrors`, so any DocFX warning fails the build. `scripts/Validate-DocFxStrictBuild.ps1` keeps every workflow build strict.

### C# examples

DocFX publishes C# code without compiling it. CI compiles every C# example in these pages against the repository's source:

- `README.md`
- `docs/articles/quickstart-api-gating.md`
- `docs/articles/aspnetcore-endpoint-governance.md`
- `docs/articles/add-asibackbone-builder-facade.md`
- `docs/articles/aspnetcore-integration-boundary.md`

The examples are compiled, not run. Examples on other pages are not checked.

The code is kept in `samples/DocumentationExamples`. When you change a C# example in a covered page, make the same change there, then run:

```powershell
./scripts/Test-DocumentationExamples.ps1
```

The sample stays outside the solution so the dedicated read-only job builds it separately. For each example, copy leading imports as `// using Namespace;` comments in the region and add the actual imports at file scope.

To cover another page, add it to this list and to `$coveredPages` in the script, and add its examples to the project in page order.

Documentation should clearly separate:

- implemented stable behavior;
- alpha, preview, or sample behavior;
- host responsibilities;
- future provider work;
- conceptual ASI Backbone inspiration;
- practical software claims.

Use cautious language. For example, say records are **signing-ready** only when built-in signing is not implemented. Do not claim tamper-evidence, legal compliance, or non-repudiation unless the implementation and documentation explicitly support those claims.

## Issue guidance

Before starting work:

- check whether an issue already exists;
- keep the issue scope small enough to review;
- describe the package boundary involved;
- identify whether the work affects Core, ASP.NET Core, EF Core, in-memory storage, docs, samples, tests, or release process;
- call out any stable API or serialized/persisted schema implications.

Good issues should include acceptance criteria or a clear expected outcome.

## Pull request guidance

Pull requests should include:

- a clear title;
- a short summary of what changed;
- testing performed, or a clear note when tests were not run;
- documentation updates when public behavior changes;
- issue closure text such as `Closes #123` when appropriate.

Prefer focused pull requests. Avoid mixing unrelated code, documentation, release, and formatting work unless the issue explicitly calls for it.

## Stable package family checklist

Before opening a pull request, consider the checklist in [Developer Checklist](docs/articles/developer-checklist.md).

At minimum, ask:

- Does this preserve Core's framework-neutral boundary?
- Does this preserve host ownership of infrastructure, persistence, routing, authentication, authorization, and execution?
- Does this change public APIs or documented behavior?
- Does this affect persisted or serialized records?
- Does this require schema-version guidance?
- Does this need package-consumer smoke coverage?
- Does this require documentation updates?
- Does the wording avoid overclaiming?

## Release-readiness reminders

For stable release work, confirm:

- package versions and release notes agree;
- public documentation links resolve;
- known limitations are documented;
- API compatibility expectations are clear;
- privacy and signing boundaries are clear;
- provider work is not implied to be stable unless explicitly released as stable;
- tests and smoke checks have been run or the PR explains why they were not run.

## Security and sensitive information

Do not include secrets, credentials, tokens, private keys, passwords, confidential data, or raw sensitive records in issues, pull requests, examples, tests, screenshots, or documentation.

Use synthetic examples and opaque identifiers in documentation and tests.

For help choosing the right channel, see the [Support Policy](SUPPORT.md). Current project ownership is recorded in [Maintainers](MAINTAINERS.md), and the authoritative decision model is defined in [GOVERNANCE.md](GOVERNANCE.md).

## Contributor License Agreement

By submitting a contribution (including but not limited to code, documentation, tests, or configuration files) to AsiBackbone via pull request, patch, or any other means, you ("Contributor") agree to the following terms:

1. **Grant of copyright license.** You grant Christopher D. Cavell, as current project steward for AsiBackbone, and all recipients of software distributed by the project a perpetual, worldwide, non-exclusive, no-charge, royalty-free, irrevocable copyright license to reproduce, prepare derivative works of, publicly display, publicly perform, sublicense, and distribute your contribution and such derivative works under the terms of the license identified in the project's LICENSE file.

2. **Grant of patent license.** You grant Christopher D. Cavell, as current project steward for AsiBackbone, and all recipients of software distributed by the project a perpetual, worldwide, non-exclusive, no-charge, royalty-free, irrevocable patent license to make, have made, use, offer to sell, sell, import, and otherwise transfer the project, where such license applies only to those patent claims licensable by you that are necessarily infringed by your contribution alone or by combination of your contribution with the project.

3. **Representations.** You represent that (a) you are legally entitled to grant the above licenses; (b) if your employer has rights to intellectual property you create, you have received permission to make this contribution on behalf of your employer; and (c) your contribution is your original creation or you have sufficient rights to submit it.

4. **No warranty.** Except as required by applicable law, you provide your contribution on an "AS IS" basis, without warranties or conditions of any kind, either express or implied.

If AsiBackbone is accepted into the .NET Foundation, contribution licensing may transition to the .NET Foundation's CLA and automated CLA bot process as part of onboarding.

Questions about this agreement may be directed to [cdcavell@gmail.com](mailto:cdcavell@gmail.com).
