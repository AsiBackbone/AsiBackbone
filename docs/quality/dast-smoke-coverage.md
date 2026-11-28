# DAST Smoke Coverage

The CI workflow uses the free, open-source OWASP ZAP Automation Framework to observe two runnable ASP.NET Core surfaces from an external client's perspective:

- `samples/PlainAspNetCoreHost`; and
- a disposable `asibackbone-webapi` host generated from the `AsiBackbone.Templates` package produced by the same workflow run.

The packaged template is expected to return `403 Forbidden` from its governed sample endpoint because the scaffold deliberately registers no authentication scheme. That fail-closed response is the target's readiness signal and part of the observed baseline.

This is deliberately bounded runtime evidence. It does not scan framework assemblies, certify AsiBackbone or a consumer application as secure, prove host authorization rules are complete, or replace threat modeling, source/dependency/container analysis, code review, manual abuse-case testing, or penetration testing.

## Safety boundary

The `OWASP ZAP DAST smoke` job:

- runs only on Linux after `build-test-pack` succeeds;
- lets the operating system select ephemeral ports on explicit `127.0.0.1` listeners;
- uses Docker host networking only so ZAP can reach those loopback listeners;
- accepts only an explicit `http://127.0.0.1:<port>` target;
- mounts the repository read-only into the scanner and grants write access only to the target's report directory;
- runs spidering and passive analysis, with no `activeScan` job;
- excludes the known state-changing demonstration routes so any later active phase requires a deliberate scope review;
- uses `contents: read` and cannot create or update issues;
- pins the official ZAP 2.17 stable image by immutable digest; and
- stops target processes and removes temporary generated state even when scanning fails.

The checked-in `scripts/Validate-DastPlans.ps1` validator fails if a plan enables `activeScan`, introduces a literal external target, drops scope-only passive scanning, or omits the bounded spider, passive wait, or JSON/HTML reports. Its self-test first proves those unsafe fixtures are rejected.

## Report-only rollout

The initial baseline records High, Medium, Low, and Informational alert-rule counts in the job summary and uploads separate target-specific JSON/HTML report artifacts for five days. ZAP warnings are preserved as evidence but do not fail CI. Scanner execution errors, missing reports, invalid plans, non-loopback targets, target startup failures, or cleanup problems do fail the job.

Before any alert threshold becomes required, maintainers must:

1. review the baseline for both targets;
2. classify each alert as a defect, acceptable behavior, scanner limitation, or out of scope;
3. record only rule-and-URL-scoped filters with a rationale, owner, and review condition;
4. prove a controlled, unsuppressed regression crosses the intended threshold; and
5. separately approve enforcement for new unsuppressed Medium or High alerts.

## Local reproduction

Local scanning requires Linux or WSL with Docker, Bash, `jq`, the SDK selected by `global.json`, and a populated `artifacts/packages` directory. The official stable image is pinned to the same digest used by CI:

```bash
ZAP_IMAGE='ghcr.io/zaproxy/zaproxy:stable@sha256:9624669db72f54d86c4b46a7064518bd9bf79d8c61a4c31befa9923489f328af'
```

Validate the plans before starting a target:

```powershell
./scripts/Validate-DastPlans.ps1 -SelfTest
./scripts/Validate-DastPlans.ps1
```

Build and start the plain sample on a dedicated local port, then scan it from another shell (CI selects an ephemeral port instead):

```bash
dotnet restore samples/PlainAspNetCoreHost/AsiBackbone.Samples.PlainAspNetCoreHost.csproj --locked-mode
dotnet build samples/PlainAspNetCoreHost/AsiBackbone.Samples.PlainAspNetCoreHost.csproj --configuration Release --no-restore
ASPNETCORE_ENVIRONMENT=Development \
ASPNETCORE_URLS=http://127.0.0.1:5081 \
ConnectionStrings__AsiBackbone='Data Source=/tmp/asibackbone-dast-sample.db' \
dotnet run --project samples/PlainAspNetCoreHost/AsiBackbone.Samples.PlainAspNetCoreHost.csproj --configuration Release --no-build --no-restore --no-launch-profile
```

```bash
bash eng/dast/run-zap-plan.sh .zap/plain-sample.yaml http://127.0.0.1:5081 plain-sample "$ZAP_IMAGE"
```

To reproduce the packaged-template target, first populate `artifacts/packages` using the repository's normal Release pack process, then run:

```bash
bash eng/dast/prepare-packaged-template.sh artifacts/packages /tmp/asi-backbone-dast-template
ASPNETCORE_ENVIRONMENT=Development \
ASPNETCORE_URLS=http://127.0.0.1:5082 \
dotnet run --project /tmp/asi-backbone-dast-template/AsiBackboneDastTemplate/AsiBackboneDastTemplate.csproj --configuration Release --no-build --no-restore --no-launch-profile
```

```bash
bash eng/dast/run-zap-plan.sh .zap/packaged-template.yaml http://127.0.0.1:5082 packaged-template "$ZAP_IMAGE"
```

Reports are written beneath `artifacts/dast/<target>/`. Review them for unexpected origins, sensitive data, and alert ownership before sharing their contents.

## References

- [Organization decision: staged OWASP ZAP DAST baseline](https://github.com/orgs/AsiBackbone/discussions/73)
- [Implementation issue #986](https://github.com/AsiBackbone/AsiBackbone/issues/986)
- [ZAP Docker images](https://www.zaproxy.org/docs/docker/about/)
- [ZAP Automation Framework](https://www.zaproxy.org/docs/automate/automation-framework/)
