# AsiBackbone Product Documentation

This section organizes the Accountable Systems Infrastructure documentation for the stable `7.x` release line around product implementation, API use, operations, compatibility, and release evidence.
AsiBackbone is a .NET governance package family for accountable software decision flow. See [Project Boundaries and Non-Claims](project-boundaries.md) for the canonical boundary reference.

## Documentation ownership

This repository is authoritative for concrete AsiBackbone package, API, configuration, runtime, integration, security, operations, compatibility, release, and maintainer behavior. See [Documentation Ownership](documentation-ownership.md) for the cross-repository ownership matrix.

General architectural education belongs in [AsiBackbone Learning](https://asibackbone.github.io/Learning/) ([source](https://github.com/AsiBackbone/Learning)). Former conceptual URLs in this repository are retained as short product-mapping stubs for bookmark and inbound-link continuity; the left navigation now points directly to the canonical Learning treatments.

## Current stable package posture

Stable `7.x` package family. The current release is `7.5.11`.

`7.5.11` compiles documentation C# examples in CI, corrects two examples that did not build, and refreshes the .NET SDK pin and optional sample and repository tooling without changing public APIs, durable contracts, or runtime decision
behavior.

Managed assemblies retain binary identity `7.0.0.0` throughout the compatible `7.x` line.

Released stable package surfaces include Core, DependencyInjection,
Storage.InMemory, EntityFrameworkCore, AspNetCore, Testing, Templates,
Analyzers, OpenTelemetry, Signing.LocalDevelopment, and Signing.ManagedKey.

Consumers upgrading from `4.0.0` must review the
[5.0.0 Migration Guide](upgrade-400-to-500.md). Hosts that persist the affected
enums as integers need a data migration, and call sites that relied on
permissive validation defaults now have to state what they are validating
against.

Event Hubs, Purview, Azure-specific non-signing SDK adapters, Aspire runtime
packages, robotics, immutable storage, and additional non-signing provider
packages remain design-only, strategy-only, sample-only, host-owned, or
future-provider work unless a later stable release explicitly ships them.

The release process includes explicit [Release Cadence and Readiness](release-cadence-and-readiness.md) guidance for patch, minor, and major release selection, package metadata, Source Link, SBOM/provenance, documentation links, and future package identity or namespace changes.
The current verification evidence is the [7.5.11 Consumer Verification Guide](consumer-verification-7511.md).
Consumers moving from the previous stable line must also follow the [Upgrade from 6.x to 7.0](upgrade-600-to-700.md) guide.

## Search and navigation

Use the header search box for package names, API concepts, and article titles. Search is enabled for the published DocFX site; if a newly merged page is missing from results, wait for the documentation publish workflow to finish and refresh the browser cache. Source files live under `docs/` in the repository, and the site header includes a Repository link for source review or edits.

## Overview

Use these pages to establish the product boundary before integrating the packages.

* [Project Boundaries and Non-Claims](project-boundaries.md)
* [Package and Integration Boundaries](integration-boundaries.md)
* [Target Framework Support](target-framework-support.md)
* [Documentation Ownership](documentation-ownership.md)
* [6.0 Product Terminology](terminology-600.md)
* [AsiBackbone API Terminology Map](terminology-map.md)
* [AsiBackbone API Glossary](glossary.md)
* [Core Governance Flow Diagrams](core-governance-flow-diagrams.md)

## Get started

* [Adoption and Target Use Cases](use-cases.md)
* [Implementation-First Adoption Path](implementation-first-adoption.md)
* [First 15 Minutes: Standard API Gating](quickstart-api-gating.md)
* [AddAsiBackbone Builder Facade](add-asibackbone-builder-facade.md)
* [Getting Started](getting-started.md)
* [Progressive Adoption Ladder](progressive-adoption.md)
* [dotnet new Templates](templates.md)
* [Reference Deployment: Plain ASP.NET Core Host Evidence](reference-deployment.md)

## Packages & API

Use the [Generated API Reference](../api-reference.md) for public types and members. These guides explain package-level integration boundaries and supported extension surfaces.

* [Core API Domain Model](core-domain-language.md)
* [ASP.NET Core Integration Boundary](aspnetcore-integration-boundary.md)
* [ASP.NET Core Endpoint Governance](aspnetcore-endpoint-governance.md)
* [EF Core Integration Boundary](ef-core-integration-boundary.md)
* [EF Core JSON Metadata Storage](ef-core-json-metadata-storage.md)
* [EF Core Host Ownership and Migration Guidance](ef-core-host-ownership-and-migrations.md)
* [Testing Harness](testing-harness.md)
* [Roslyn Analyzers](roslyn-analyzers.md)
* [OpenTelemetry Governance Emission Provider](opentelemetry-governance-emission-provider.md)
* [Signing Provider Package Boundary](signing-provider-package-boundary.md)
* [Managed-Key Signing Provider](managed-key-signing-provider.md)
* [Schema Versioning](schema-versioning.md)
* [API Compatibility and SemVer](api-compatibility-and-semver.md)

## Implementation guides

These pages describe what the runtime does and how hosts participate in the governed decision flow.

* [Policy Evaluator Pipeline](policy-evaluator-pipeline.md)
* [Threat Model Contributors](threat-model-contributors.md)
* [Threat Outcome Reason Selection](threat-outcome-reason-selection.md)
* [Threat Metadata Provenance](threat-metadata-provenance.md)
* [Constraint Exception Policy](constraint-exception-policy.md)
* [Strict Governance Profile](strict-governance-profile.md)
* [Regulated Governance Profile](regulated-governance-profile.md)
* [Custom Decision Policy Examples](custom-decision-policy-examples.md)
* [Acknowledgment Workflow](dynamic-liability-handshake.md)
* [Host-Owned Execution Enforcement](host-owned-execution-enforcement.md)
* [Host Mutation Accountability](host-mutation-accountability.md)
* [Actor-Type Claim Trust Boundary](actor-type-claim-trust-boundary.md)
* [Evaluator Concurrency Contract](evaluator-concurrency-contract.md)
* [High-Throughput Host Service Guidance](high-throughput-host-services.md)
* [Endpoint Governance Development Diagnostics](endpoint-governance-development-diagnostics.md)

## Security & operations

These pages cover production hardening, durable audit/outbox behavior, observability, DLP, signing, verification, capability proof, and regulated-system concerns.

* [Production Hardening: Evaluator and Outbox Configuration](production-hardening-evaluator-and-outbox.md)
* [Durable Audit and Outbox Persistence](durable-audit-outbox-persistence.md)
* [Governance Outbox Delivery Semantics](governance-outbox-delivery-semantics.md)
* [Hosted Governance Outbox Drain](hosted-governance-outbox-drain.md)
* [Outbox Multi-Worker Concurrency](outbox-multi-worker-concurrency.md)
* [Outbox Drain Reliability and Alerting](outbox-drain-reliability-and-alerting.md)
* [Governance Outbox Poison-Message Controls](governance-outbox-poison-message-controls.md)
* [Observability and Governance Emission Architecture](observability-and-governance-emission-architecture.md)
* [Governance Emission Contract](governance-emission-contract.md)
* [Safe Audit and Telemetry Data](safe-audit-telemetry-data.md)
* [DLP and Classification Failure Policy](dlp-classification-failure-policy.md)
* [DLP and Classification Scanner Integration](dlp-classification-scanner-integration.md)
* [Signing-Ready Receipts and Key Handling](signing-ready-receipts-and-key-handling.md)
* [Signed Audit and Outbox Records](signed-audit-and-outbox-records.md)
* [Verification Policy and Result Handling](verification-policy-and-result-handling.md)
* [Key Rotation and Retired-Key Verification](key-rotation-and-retired-key-verification.md)
* [Capability Grant Hardening](capability-grant-hardening.md)
* [Capability Proof Trust Pinning](capability-proof-trust-pinning.md)
* [Signed Capability Grants at Endpoints](signed-capability-grants.md)
* [Cryptographic Security Posture and Production Guidance](cryptographic-security-posture.md)
* [Production Managed-Key Integration Guide](production-managed-key-integration.md)
* [Regulated Storage and Signing Verification Checklist](regulated-storage-and-signing-verification-checklist.md)
* [NuGet Package Signing Decision Record](nuget-package-signing-decision.md)

## Samples & scenarios

* [Plain ASP.NET Core Host Sample](plain-aspnetcore-host-sample.md)
* [Aspire AppHost Sample](aspire-apphost-sample.md)
* [NetCoreApplicationTemplate Host Validation](netcoreapplicationtemplate-host-validation.md)
* [NCAT Audit Completion Adapter](ncat-audit-completion-adapter.md)
* [AI Agent Gateway](scenarios/ai-agent-gateway.md)
* [Human Approval Before AI Tool Execution](scenarios/human-approval-before-ai-tool-execution.md)
* [High-Risk Administrative Action](scenarios/high-risk-administrative-action.md)
* [Sensitive Data Access Request](scenarios/sensitive-data-access-request.md)
* [Deployment or Infrastructure Change Gate](scenarios/deployment-or-infrastructure-change-gate.md)
* [Robotics Operational Gateway](scenarios/robotics-operational-gateway.md)

## Releases & compatibility

Start with the current release and compatibility rules. Older release notes, consumer-verification guides, and upgrade records are preserved under [Releases & Compatibility](../releases/index.md) so they remain easy to find without dominating the implementation navigation.

* [7.5.11 Release Notes](release-notes-7511.md)
* [7.5.11 Release Readiness Record](release-readiness-7511.md)
* [7.5.11 Consumer Verification Guide](consumer-verification-7511.md)
* [7.5.10 Release Notes](release-notes-7510.md)
* [7.5.10 Release Readiness Record](release-readiness-7510.md)
* [7.5.10 Consumer Verification Guide](consumer-verification-7510.md)
* [7.5.9 Release Notes](release-notes-759.md)
* [7.5.9 Release Readiness Record](release-readiness-759.md)
* [7.5.9 Consumer Verification Guide](consumer-verification-759.md)
* [7.5.8 Release Notes](release-notes-758.md)
* [7.5.8 Release Readiness Record](release-readiness-758.md)
* [7.5.8 Consumer Verification Guide](consumer-verification-758.md)
* [7.5.7 Release Notes](release-notes-757.md)
* [7.5.7 Release Readiness Record](release-readiness-757.md)
* [7.5.7 Consumer Verification Guide](consumer-verification-757.md)
* [7.5.6 Release Notes](release-notes-756.md)
* [7.5.6 Release Readiness Record](release-readiness-756.md)
* [7.5.6 Consumer Verification Guide](consumer-verification-756.md)
* [7.5.5 Release Notes](release-notes-755.md)
* [7.5.5 Release Readiness Record](release-readiness-755.md)
* [7.5.5 Consumer Verification Guide](consumer-verification-755.md)
* [7.5.4 Release Notes](release-notes-754.md)
* [7.5.4 Release Readiness Record](release-readiness-754.md)
* [7.5.4 Consumer Verification Guide](consumer-verification-754.md)
* [7.5.3 Release Notes](release-notes-753.md)
* [7.5.3 Release Readiness Record](release-readiness-753.md)
* [7.5.3 Consumer Verification Guide](consumer-verification-753.md)
* [7.5.2 Release Notes](release-notes-752.md)
* [7.5.2 Release Readiness Record](release-readiness-752.md)
* [7.5.2 Consumer Verification Guide](consumer-verification-752.md)
* [7.5.0 Release Notes](release-notes-750.md)
* [7.5.0 Release Readiness Record](release-readiness-750.md)
* [7.5.0 Consumer Verification Guide](consumer-verification-750.md)
* [7.4.0 Release Notes](release-notes-740.md)
* [7.4.0 Consumer Verification Guide](consumer-verification-740.md)
* [7.3.0 Release Notes](release-notes-730.md)
* [7.3.0 Consumer Verification Guide](consumer-verification-730.md)
* [7.2.1 Release Notes](release-notes-721.md)
* [7.2.1 Consumer Verification Guide](consumer-verification-721.md)
* [7.2.0 Release Notes](release-notes-720.md)
* [7.2.0 Consumer Verification Guide](consumer-verification-720.md)
* [7.1.1 Release Notes](release-notes-711.md)
* [7.1.1 Consumer Verification Guide](consumer-verification-711.md)
* [7.1.0 Release Notes](release-notes-710.md)
* [7.1.0 Consumer Verification Guide](consumer-verification-710.md)
* [7.0.0 Release Notes](release-notes-700.md)
* [6.0.0 Release Readiness Record](release-readiness-600.md)
* [6.0.0 Consumer Verification Guide](consumer-verification-600.md)
* [Upgrade from 6.x to 7.0](upgrade-600-to-700.md)
* [API Compatibility and SemVer](api-compatibility-and-semver.md)
* [Schema Versioning](schema-versioning.md)
* [Target Framework Support](target-framework-support.md)
* [Release and Upgrade History](../releases/index.md)

## Maintainer / quality evidence

Release-readiness records, benchmark reviews, coverage/mutation/concurrency evidence, documentation-claim validation, and maintainer checklists are published under [Maintainer & Quality Evidence](../maintainers/index.md). They remain searchable and public, but are intentionally outside the normal consumer implementation path.

## Historical records

Superseded design proposals, alpha-era package/readiness records, and historical API reviews are preserved under [Historical and Superseded Records](../history/index.md). These records are retained for traceability and should not be read as current package behavior.

## Learn the architecture

For general architecture concepts, tutorials, comparisons, tradeoffs, labs, and broader governed-execution education, use [AsiBackbone Learning](https://asibackbone.github.io/Learning/).

Former conceptual URLs remain searchable as short continuity stubs, but canonical educational navigation points directly to Learning. Product-specific implementation, API, security, operations, compatibility, and release content remains authoritative here.

## Read next

- [Implementation-First Adoption Path](implementation-first-adoption.md)
- [First 15 Minutes: Standard API Gating](quickstart-api-gating.md)
- [Generated API Reference](../api-reference.md)
