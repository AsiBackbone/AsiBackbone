# AsiBackbone 7.5.11 Consumer Verification Guide

This guide describes checks for the `7.5.11` package family. Perform artifact
verification against the published `v7.5.11` GitHub Release and NuGet packages
after publication; this guide alone is not evidence of publication.

## Confirm compatibility and package metadata

- Package IDs remain `AsiBackbone.*`, and the target remains `net10.0`.
- Managed assemblies retain `AssemblyVersion` `7.0.0.0`.
- Package and file versions are `7.5.11` and `7.5.11.0`.
- Public APIs, durable schemas, canonical wire values, documented defaults,
  and runtime decision logic are unchanged from `7.5.10`.
- Third-party dependency minimums for the libraries are unchanged from `7.5.10`.
- The packed `AsiBackbone.Analyzers` assembly references
  Microsoft.CodeAnalysis 5.9.0.0, matching the compiler in the supported .NET
  10 SDK.

## Verify the published artifacts

Download an adopted package, its Sigstore bundle, and the release evidence:

```powershell
gh release download v7.5.11 --repo AsiBackbone/AsiBackbone --pattern 'AsiBackbone.Core.7.5.11.nupkg*'
gh release download v7.5.11 --repo AsiBackbone/AsiBackbone --pattern 'release-evidence-manifest.json'
$sourceCommit = (Get-Content release-evidence-manifest.json -Raw | ConvertFrom-Json).sourceCommit

cosign verify-blob AsiBackbone.Core.7.5.11.nupkg `
  --bundle AsiBackbone.Core.7.5.11.nupkg.sigstore.json `
  --certificate-identity 'https://github.com/AsiBackbone/AsiBackbone/.github/workflows/publish-packages.yml@refs/tags/v7.5.11' `
  --certificate-oidc-issuer https://token.actions.githubusercontent.com `
  --certificate-github-workflow-repository AsiBackbone/AsiBackbone `
  --certificate-github-workflow-ref refs/tags/v7.5.11 `
  --certificate-github-workflow-sha $sourceCommit `
  --certificate-github-workflow-trigger push

gh attestation verify ./AsiBackbone.Core.7.5.11.nupkg --repo AsiBackbone/AsiBackbone
```

Confirm independently that `v7.5.11` points to `$sourceCommit`. Compare SHA-256
hashes with `release-evidence-manifest.json` and repeat for every adopted
package. A bundle covers the exact GitHub release build package.

NuGet.org adds its repository signature after publication. Download the package
independently from NuGet.org and require successful repository-signature
verification:

```powershell
New-Item -ItemType Directory -Force .\nuget-org | Out-Null

Invoke-WebRequest `
  https://api.nuget.org/v3-flatcontainer/asibackbone.core/7.5.11/asibackbone.core.7.5.11.nupkg `
  -OutFile .\nuget-org\AsiBackbone.Core.7.5.11.nupkg

dotnet nuget verify --all .\nuget-org\AsiBackbone.Core.7.5.11.nupkg
```

Confirm the primary signature is the expected NuGet.org repository signature.
That signature is distinct from an AsiBackbone author signature; the packages
do not carry an AsiBackbone author certificate.

## Build and exercise a clean consumer

Create a clean `net10.0` project, install only the required `AsiBackbone.*`
packages at `7.5.11`, restore, build with warnings enabled, and run the host's
tests. Exercise persistence, signing, provider, and analyzer paths where
adopted. Consumers of `AsiBackbone.EntityFrameworkCore` should run their real
provider migrations and integration tests against the resolved 10.0.16 graph.
When adopting `AsiBackbone.Analyzers`, deliberately discard a governance
decision and confirm `ASIB001` is reported before correcting the consumer.

Retain decision-before-side-effect tests and production-signing configuration
checks described in the
[7.5.10 Consumer Verification Guide](consumer-verification-7510.md).
Consumers moving from `6.x` must first complete the
[6.x to 7.0 upgrade guide](upgrade-600-to-700.md).

## Interpret maintenance scope correctly

The Web API template now references version `7.5.11` of AsiBackbone.AspNetCore,
AsiBackbone.Core, AsiBackbone.Storage.InMemory and AsiBackbone.Analyzers.
Its lock file reflects those versions. The SDK, Aspire sample, smoke-test and
tooling updates do not add dependencies to consumer applications.

See also:

- [7.5.11 Release Notes](release-notes-7511.md)
- [7.5.11 Release Readiness Record](release-readiness-7511.md)
- [Supply Chain and Provenance](supply-chain-provenance.md)
- [API Compatibility and SemVer](api-compatibility-and-semver.md)
