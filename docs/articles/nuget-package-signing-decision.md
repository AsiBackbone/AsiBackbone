# NuGet Package Signing Decision Record

| Field | Decision |
| --- | --- |
| Status | Accepted |
| Decision date | 2026-12-04 |
| Decision owner | [@cdcavell](https://github.com/cdcavell), Core Maintainer |
| Scope | NuGet package signing for the public `AsiBackbone.*` package family |
| Current decision | Adopt the organization release-signing policy; native NuGet author signing is not required |
| Supersedes | The 2026-09-20 deferral recorded [below](#superseded-decision-deferral-2026-09-20) |
| Mandatory review deadline | Discharged by this decision; the 2027-03-31 or first `8.0.0` release candidate review no longer applies |
| Next review | Event-driven, when a [reconsideration trigger](#reconsideration-triggers) occurs |

## Current decision (2026-12-04)

AsiBackbone adopts the organization
[release artifact signing and supply-chain trust policy](https://github.com/AsiBackbone/.github/blob/main/assurance/SIGSTORE.md)
([AsiBackbone/.github#83](https://github.com/AsiBackbone/.github/issues/83)).
Under it, native NuGet author signing with an AsiBackbone-controlled certificate
is **not required**. The 2026-09-20 deferral is replaced by this closed decision,
and its mandatory review deadline is discharged. The organization maintainers own
the shared policy; this record applies it to the `AsiBackbone.*` packages.

### Rationale

- Every distribution channel already carries its own verifiable evidence: the
  NuGet.org repository signature on registry packages, a Sigstore keyless
  signature over each GitHub release build package, GitHub build-provenance
  attestations, per-package SBOMs, hashes, and Source Link metadata.
- A keyless signature bound to the exact release workflow, tag, and commit is a
  more specific origin claim than a long-lived certificate, and it leaves no
  persistent key to custody, rotate, or leak.
- The custody, continuity, and recovery obligations described in the superseded
  record are unchanged. Taking them on is not justified without a consumer,
  contractual, regulatory, or threat need that the layered controls cannot meet.
- Carrying an open-ended deferral implied pending implementation work that the
  organization has decided not to require.

### Signals and how to verify each

| Signal | Applies to | Verification |
| --- | --- | --- |
| NuGet.org repository signature | Package bytes NuGet.org serves | `dotnet nuget verify --all <package-path>` on the package downloaded from NuGet.org. Ordinary consumption needs nothing beyond the .NET SDK. |
| Sigstore keyless blob signature | Exact GitHub release build package, for releases after `7.5.3` | `cosign verify-blob` against the pinned `publish-packages.yml` release-tag identity. See [Supply-Chain Provenance and Package SBOMs](supply-chain-provenance.md#sigstore-keyless-signatures-for-release-build-packages). |
| GitHub build-provenance attestation | Package and SBOM digests | `gh attestation verify <file> --repo AsiBackbone/AsiBackbone` |
| Publishing authentication | The act of publishing to NuGet.org | Protected release workflow and environment; not a signature in the package |
| SBOMs, hashes, Source Link | Package inventory, integrity, and source traceability | Release-evidence manifest, SBOM manifest, and Source Link metadata |
| Native NuGet author signature | Not produced | Not required by this decision |

The repository signature and the Sigstore bundle cover different bytes. NuGet.org
repository-signs packages during ingestion, so the Sigstore bundle does not
verify a NuGet.org download, and NuGet tooling does not evaluate the bundle
during restore. None of these signals is a NuGet author signature, an
Authenticode signature on assemblies, or a runtime governance-record signature.

The package-publish workflow verifies the GitHub release build packages, their
Sigstore bundles, and their provenance before and after publication. After
publication, the `Publish Quality Reports` workflow downloads every package from
nuget.org, runs `dotnet nuget verify --all -v n` on each, fails unless each
package's primary signature is a verified nuget.org repository signature from the
`CN=NuGet.org Repository by Microsoft` certificate, and records the SDK version,
runner platform, and per-package results in its job summary. The release-evidence manifest is generated before publication,
so it names that check but does not contain its results; see
[Stable Release Validation](release-validation.md#source-link-metadata-validation).

### Consumer limitations

- A consumer whose NuGet `trustedSigners` or `signatureValidationMode`
  configuration trusts the NuGet.org repository signer can consume the packages
  NuGet.org serves. The packages are not "unsigned" from that policy's point of
  view.
- A consumer, contract, or regulator that requires an AsiBackbone author
  certificate is **not** satisfied by any current signal. Such consumers must
  apply their own approved trust process or defer adoption.
- A consumer who wants verification bound to the AsiBackbone release workflow
  must use the GitHub release build package and its Sigstore bundle, not the
  NuGet.org copy.

### Residual risks

These risks are accepted. The layered controls do not provide guarantees
equivalent to an AsiBackbone author signature.

- Registry consumers trust NuGet.org's repository signature, so NuGet.org account
  security and the publishing workflow configuration remain part of the trust
  chain.
- Keyless verification depends on Sigstore trust services and GitHub Actions
  OIDC; offline consumers need a separately distributed trusted root.
- Signatures, provenance, and SBOMs are origin and inventory evidence, not proof
  that a package is correct, secure, or free of vulnerabilities.

### Reconsideration triggers

Record a new decision in this file through a reviewed pull request when any of
the following occurs:

1. A second active maintainer can share release and certificate-rotation duties.
2. A consumer, distribution channel, contract, regulator, or organizational
   dependency policy requires AsiBackbone author-signed NuGet packages and
   cannot use the verification paths above.
3. The project enters a regulated production adoption where certificate-backed
   package identity is part of the accepted control set.
4. A suitable signing service becomes available with protected non-exportable
   keys, auditable access, rotation, revocation, and recovery procedures.
5. NuGet, NuGet.org, Sigstore, GitHub, or the .NET SDK change package-signing,
   trusted-publishing, verification, or provenance capabilities in a way that
   materially changes operational cost or assurance.
6. A publication-identity, workflow, package-source, provenance, or release
   evidence incident exposes a weakness that author signing would materially
   mitigate.
7. The package family changes publisher identity, ownership, or release
   infrastructure.
8. The organization policy changes its NuGet author-signing decision.

Adopting author signing requires a new decision that meets the
[requirements for adopting signing](#requirements-for-adopting-signing) recorded
with the superseded decision.

### What this decision does not change

No package, public API, assembly signing, or runtime governance-signing behavior
changes. Protected publishing, package and SBOM provenance, Source Link, hashes,
per-package Sigstore bundles, exact signer-identity checks, and negative
verification tests are unchanged. Release-specific acceptance criteria, including
those in [#967](https://github.com/AsiBackbone/AsiBackbone/issues/967) for the
`8.0.0` line, remain open until they actually pass. Historical release notes,
readiness records, and release artifacts are not rewritten.

## Superseded decision: deferral (2026-09-20)

This section preserves the original record. It was the current decision from
2026-09-20 until 2026-12-04 and is kept unchanged except for its status field
and a dated correction note.

| Field | Decision |
| --- | --- |
| Status | Accepted, with mandatory review (superseded 2026-12-04) |
| Decision date | 2026-09-20 |
| Decision owner | [@cdcavell](https://github.com/cdcavell), Core Maintainer |
| Scope | NuGet package signing for the public `AsiBackbone.*` package family |
| Current decision | Defer NuGet package signing |
| Next mandatory review | 2027-03-31 or before the first `8.0.0` release candidate, whichever occurs first |

### Context

AsiBackbone publishes governance and policy-control packages whose consumers may
need strong artifact identity and supply-chain evidence. NuGet repository
signing or author signing can add a certificate-backed verification signal, but
it also introduces certificate acquisition, protected key custody, rotation,
expiration, revocation, incident response, and release-continuity obligations.

The project is independently maintained. Adopting package signing without a
reviewed operational owner and recoverable key-management process could make
release availability depend on one certificate or one maintainer workstation.
That risk does not justify presenting an incomplete signing process as a strong
assurance boundary.

This decision concerns signing the distributed NuGet packages. It is separate
from the framework's signing-provider APIs and from signatures a consuming host
may apply to its own governance records.

### Decision

NuGet package signing remains deferred for the current `7.x` line. Unsigned
packages must not be described as maintainer-signed, repository-signed,
Authenticode-signed, tamper-proof, or legally non-repudiable.

The deferral is time-bounded. The maintainer must review it by 2027-03-31 or
before the first `8.0.0` release candidate, whichever comes first, even if none
of the event-driven criteria below has occurred.

### Accepted residual risk

Consumers do not receive a NuGet package signature rooted in a certificate
identity controlled by the project. A compromise of the publication identity,
release workflow, or package source therefore cannot be mitigated by requiring
an independent project package signature alone.

Consumers that require signed dependencies must treat the current packages as
not satisfying that policy and either apply their own approved trust process or
defer adoption.

> **Correction (2026-12-04):** "Unsigned" in this historical record means that the
> packages carry no AsiBackbone author signature. The packages NuGet.org serves are
> repository-signed by NuGet.org, so a consumer policy that trusts the NuGet.org
> repository signer accepts them. Only a policy that requires an AsiBackbone author
> certificate is not satisfied. See [Consumer limitations](#consumer-limitations).

### Compensating controls

Until signing is adopted, the release process maintains distinct trust signals:

- publication through the official NuGet package source;
- protected, reviewable release workflows and environment boundaries;
- immutable Git tags and public source history;
- Source Link repository URL and commit metadata;
- one SPDX SBOM per package plus package and SBOM SHA-256 mappings;
- durable SBOM and release-evidence assets on each GitHub release;
- GitHub build-provenance attestations for package and SBOM subjects;
- Sigstore keyless blob signatures, attached as `<package-file>.sigstore.json`
  bundles, over each GitHub release build package for releases after `7.5.3`;
  and
- consumer-retained package hashes and independent vulnerability review.

None of these controls is described as equivalent to NuGet package signing.

### Relationship to Sigstore release-artifact signatures

Sigstore keyless signatures were added to the release workflow under
[#933](https://github.com/AsiBackbone/AsiBackbone/issues/933) as a compensating
control. They do not adopt NuGet package signing and do not change this
decision:

| Signal | Status | Assurance |
| --- | --- | --- |
| Sigstore keyless blob signature | Adopted for releases after `7.5.3` | Binds the exact GitHub release build package to the protected `publish-packages.yml` workflow identity for the release tag through a short-lived Fulcio certificate and a Rekor transparency-log entry. |
| GitHub build-provenance attestation | Adopted | Binds package and SBOM digests to the building workflow run. |
| NuGet.org repository signature | Applied by NuGet.org | Identifies the bytes NuGet.org serves; not an AsiBackbone signature. |
| Native NuGet author signing | Deferred by this record | Would bind package bytes to an AsiBackbone-controlled certificate identity. |

The Sigstore bundle is a detached signature over the GitHub release build
package. NuGet.org repository-signs packages during ingestion, so it does not
verify a NuGet.org download, and NuGet tooling does not evaluate it during
restore. A consumer whose policy requires signed NuGet packages is therefore not
satisfied by the Sigstore bundle alone. The signer identity, verification
commands, and failure behavior are documented in
[Supply-Chain Provenance and Package SBOMs](supply-chain-provenance.md#sigstore-keyless-signatures-for-release-build-packages).

### Mandatory early re-evaluation criteria

Re-evaluate this decision before the scheduled date when any of the following
occurs:

1. A second active maintainer can share release and certificate-rotation duties.
2. A consumer, distribution channel, regulator, or organizational dependency
   policy requires signed NuGet packages.
3. The project enters a regulated production adoption where certificate-backed
   package identity is part of the accepted control set.
4. A suitable signing service becomes available with protected non-exportable
   keys, auditable access, rotation, revocation, and recovery procedures.
5. NuGet or GitHub changes its package-signing, trusted-publishing, or
   provenance capabilities in a way that materially changes operational cost or
   assurance.
6. A publication-identity, workflow, package-source, provenance, or release
   evidence incident exposes a weakness that package signing would materially
   mitigate.
7. The package family changes publisher identity, ownership, or release
   infrastructure.

### Requirements for adopting signing

A proposal to adopt signing must define and validate:

- author signing, repository signing, or both, including the assurance each is
  intended to provide;
- certificate issuer, identity, acquisition, renewal, and revocation;
- protected key custody and least-privilege release access;
- rotation, expiry monitoring, backup, recovery, and maintainer succession;
- stable-release versus preview and local-development signing behavior;
- verification instructions and failure policy for consumers;
- transition behavior for previously unsigned packages; and
- coordinated updates to `SECURITY.md`, release workflows, release validation,
  release notes, and consumer verification guidance.

### Review record

The decision was reviewed for the `7.0.0` release on 2026-09-20. No adopted
certificate owner, recoverable key-custody process, or consumer requirement
changed the original operational assessment. The project therefore retains the
deferral and its compensating controls for the `7.x` line and advances the next
major-boundary review trigger to the first `8.0.0` release candidate.

At each review, update the decision date, status, rationale, next review date,
and any triggered criteria. If deferral continues, record why the residual risk
and compensating controls remain acceptable rather than carrying the prior
decision forward implicitly.
