# AsiBackbone 7.5.11 Release Notes

Release date: 2027-01-01

This maintenance patch compiles documentation C# examples in CI, corrects two examples that did not build, and refreshes the .NET SDK pin and optional sample and repository tooling.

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

## Upgrade actions

1. Update adopted `AsiBackbone.*` packages to `7.5.11` together.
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

Stable publication occurs only from the protected `v7.5.11` tag after the
release-preparation pull request is merged to `main` and required hosted checks
pass on the release candidate. The date above is the planned release date;
publication and hosted evidence must be verified separately.

See also:

- [7.5.11 Release Readiness Record](release-readiness-7511.md)
- [7.5.11 Consumer Verification Guide](consumer-verification-7511.md)
- [7.5.10 Release Notes](release-notes-7510.md)
- [Supply Chain and Provenance](supply-chain-provenance.md)
- [API Compatibility and SemVer](api-compatibility-and-semver.md)
