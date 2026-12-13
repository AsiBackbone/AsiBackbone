# DAST Smoke Coverage

The CI workflow uses the free, open-source OWASP ZAP Automation Framework to observe two runnable ASP.NET Core surfaces from an external client's perspective:

- `samples/PlainAspNetCoreHost`; and
- a disposable `asibackbone-webapi` host generated from the `AsiBackbone.Templates` package produced by the same workflow run.

The packaged template is expected to return `403 Forbidden` from its governed sample endpoints because the scaffold deliberately registers no authentication scheme. That fail-closed response is the target's readiness signal and part of the observed baseline.

This is deliberately bounded runtime evidence. Results cover only these two demonstration hosts as configured in CI. They do not scan framework assemblies, certify AsiBackbone or a consumer application as secure, prove host authorization rules are complete, or replace threat modeling, source/dependency/container analysis, code review, manual abuse-case testing, or penetration testing. A consumer integration with different middleware, authentication, persistence, or routes is not covered.

## Safety boundary

The `OWASP ZAP DAST smoke` job:

- runs only on Linux after `build-test-pack` succeeds, and builds both targets from the current commit's outputs;
- lets the operating system select ephemeral ports on explicit `127.0.0.1` listeners, with Development configuration and run-scoped SQLite or in-memory state;
- caps each target's .NET GC heap at 512 MiB (`DOTNET_GCHeapHardLimit`), so in-memory audit receipts written by attack requests cannot grow without bound, and fails the scan step if the target is no longer running afterwards (a crash or heap exhaustion would otherwise show only as connection errors);
- uses Docker host networking only so ZAP can reach those loopback listeners, and caps the scanner container at 4 GB of memory with no swap, 2 CPUs, and 1,024 processes;
- enforces the `Medium` threshold in CI: `run-zap-plan.sh` rejects any other value, so Medium alerts can never be waved through by a higher threshold;
- accepts only an explicit `http://127.0.0.1:<port>` target and anchors each plan's context to that origin, regex-escaped so its dots match only literal dots;
- accepts only the two reviewed target labels (`plain-sample` and `packaged-template`) and runs each with its own plan, `.zap/<label>.yaml`, so a plan can never run under another target's label, dispositions, or report directory;
- mounts the repository read-only into the scanner and grants write access only to the target's report directory;
- seeds only `GET` requests, never submits forms, and excludes the state-changing demonstration routes (governed `POST` endpoints and the acknowledgment challenge store). The plain sample's `/sample/decision`, which writes one record per request, is requested by discovery and analyzed passively but excluded from the active scan;
- runs one active scan per target, limited to 5 minutes overall, 1 minute per rule, and 2 threads, with every rule off except a reviewed allowlist whose requests stay on the scanned origin. Out-of-band rules that would contact an external callback service (for example Log4Shell, Text4Shell, SSRF, and XXE), remote file inclusion, persistent XSS, and time-based or database-specific injection variants stay off. Server-side code, OS command, and template injection probes also stay off because the targets run unsandboxed on the runner;
- uses `contents: read` and cannot create or update issues;
- pins the official ZAP 2.17 stable image by immutable digest; and
- stops target processes, removes the scanner container, and removes temporary generated state even when scanning fails, times out, or is cancelled. Timing out or cancelling a scan step kills only the Docker client, so `run-zap-plan.sh` gives each scanner container a fixed per-target name and the unconditional cleanup step removes it by that name, failing if it remains.

`scripts/Validate-DastPlans.ps1` fails if a plan adds anything to its fixed skeleton (top level `env` then `jobs`, and `env` holding only `contexts` and `parameters`, so no `proxy` or `vars` mapping can reroute or reparameterize the scanner), changes its failure handling (it must set `failOnError: true` and `continueOnFailure: false`, so any job error fails the plan; `failOnWarning` stays `false` because the packaged template's spider always warns on its expected `403`), drops a reviewed exclusion or adds an unreviewed one, lets the plain sample's active scan reach `/sample/decision`, pairs an active-only exclusion with in-scope-only passive scanning (or scans out of scope without one), widens or unanchors its scope, introduces a literal URL, references any variable other than `TARGET_URL`, `TARGET_URL_REGEX`, or `REPORT_SLUG`, seeds any request off the target origin, starts a context or the spider anywhere but the origin root, seeds a requestor URL that reaches a reviewed exclusion (the requestor ignores context exclusions) or more than 8 requestor URLs, raises the active-scan strength above `low`, seeds a non-`GET` request, omits the passive-scan canary, submits forms, adds a second or unbounded active scan, enables an unreviewed active rule, drops a reviewed rule, leaves any rule without an explicit `low` or `medium` threshold (so a listed rule cannot be switched off or desensitized), places any setting other than at its reviewed position in canonical block-style YAML (so a bound cannot be moved where ZAP ignores it, and an active-scan `url`, `user`, or named `policy` is rejected), lets the spider or passive-scan wait exceed 2 minutes or a single active rule exceed 1 minute, lets the spider crawl deeper than 5 levels, past 20 children per node, or with more than 2 threads (or accept cookies), or omits the URL export or JSON/HTML reports. Its self-test first proves those unsafe fixtures are rejected.

## Alert gate

`scripts/Test-DastAlertGate.ps1` evaluates each target's JSON report and exported URL list. It fails the job when:

- the report or the dispositions file repeats a JSON property (PowerShell's JSON conversion would otherwise silently keep the last value, so a repeated `riskcode` or `reviewBy` could replace the reviewed one);
- any report site, alert instance, or requested URL is outside the target's loopback origin;
- the passive-scan canary is missing. Each plan requests `/sample/decision?password=zap-passive-canary`, which rule 10024 always flags, so a scanner that analyzed nothing cannot look clean; or
- a Medium or High alert has an instance that no in-force reviewed disposition covers.

Low and Informational alerts are reported but do not fail CI. Scanner execution errors, missing reports, invalid plans, non-loopback targets, target startup failures, and cleanup problems also fail the job. Each target writes its own job summary and uploads separate JSON/HTML reports, URL export, and target log for five days.

The summary and exit status come from the same evaluated result. Its first line names the scan target, verdict, configured threshold, and number of unsuppressed instances at or above that threshold. Scope and passive-scanner checks are reported separately, so a missing canary or scope failure cannot resemble a clean scan. The severity table always shows High, Medium, Low, and Informational rows, including zero rows, and counts instances rather than alert types. The following rule table retains alert-type detail and an explicit Unsuppressed column. Only rule 10024 on the designated canary URL is labeled as a scanner-check instance; other occurrences of rule 10024 are ordinary findings, and the scanner check remains in the Informational totals.

For example, a passing synthetic result can render as:

```text
Target: plain-sample | Gate: passed | Threshold: Medium | Unsuppressed instances at or above threshold: 0
- Scope guard: passed
- Scanner check: detected

| Risk | Detected | Suppressed | Unsuppressed |
| --- | ---: | ---: | ---: |
| High | 1 | 1 | 0 |
| Medium | 0 | 0 | 0 |
| Low | 0 | 0 | 0 |
| Informational | 4 | 0 | 4 |
```

The applied-disposition explanation immediately below that severity table identifies the rule, a query-redacted safe scope, matched instance count, reviewed classification and rationale, owner, review date, review trigger, and any scanner-field conditions. The rule table then shows how distinct alert types contributed to the instance totals.

A second High instance outside the reviewed scope changes the same result to a failure:

```text
Target: plain-sample | Gate: FAILED | Threshold: Medium | Unsuppressed instances at or above threshold: 1
- Scope guard: passed
- Scanner check: detected

| Risk | Detected | Suppressed | Unsuppressed |
| --- | ---: | ---: | ---: |
| High | 2 | 1 | 1 |
| Medium | 0 | 0 | 0 |
| Low | 0 | 0 | 0 |
| Informational | 4 | 0 | 4 |
```

These are synthetic interpretation examples, not permanent release counts or security-clearance claims.

### Dispositions

Reviewed exceptions live in `.zap/alert-dispositions.json`. Each entry names exactly one rule, one target (`plain-sample` or `packaged-template`), one anchored path pattern relative to the ephemeral origin (for example `^/sample/decision$`), a classification (`acceptable-behavior`, `scanner-limitation`, or `out-of-scope`), a rationale, an owner, a `reviewBy` date no more than 180 days ahead (so no disposition is permanent in practice), and a review condition. The gate rejects broad, unanchored, or alternating patterns and any pattern that matches the canary. An entry past its `reviewBy` date suppresses nothing, and an entry that matched nothing is listed separately in the summary for removal.

Two optional fields make scanner-dependent reasoning explicit:

- `confidence` uses a reviewed name: `False Positive`, `Low`, `Medium`, `High`, or `Confirmed`. The gate maps the traditional JSON report's alert-level numeric string before comparison: `"0"` = False Positive, `"1"` = Low, `"2"` = Medium, `"3"` = High, and `"4"` = Confirmed. A missing, nonnumeric, or unknown code does not match.
- `evidenceCondition: "empty"` requires the instance-level ZAP `evidence` field to be present and the empty string. Disposition files never contain response evidence or an evidence regular expression.

Use these fields whenever the reviewed rationale relies on low confidence or absent evidence. A missing required scanner field is insufficient to verify the condition and leaves the instance unsuppressed. A changed confidence value, any new evidence, a missing `evidence` field when emptiness is required, a different rule, target, or path, or an expired review date also leaves it unsuppressed. ZAP's `riskcode` supplies severity, `pluginid` supplies the rule, alert-level `confidence` supplies confidence, `instances[].uri` supplies the scoped path, `instances[].evidence` supplies only the match condition, and `count` bounds the total. If `count` exceeds the listed instances, every unlisted instance is unsuppressed because its conditions cannot be verified.

Summaries do not print evidence, payloads, cookies, credentials, or query values. Scanner-provided names and reviewed prose are HTML/Markdown escaped, out-of-scope URLs omit user information and query values, and query-bearing disposition patterns are described only by their path plus a note that the query is constrained.

Defects are fixed rather than dispositioned. Never widen exclusions, lower the threshold, or add a disposition merely to make CI pass.

## Rollout record

1. **Report-only passive scans** for both targets landed first (#987).
2. **Baseline review.** The report-only baseline (CI run 46195833892) raised one alert: Low rule 10021 (X-Content-Type-Options header missing) on the plain sample's `/` and `/sample/decision`. It was classified as a sample defect and fixed: the sample now sends `X-Content-Type-Options: nosniff` on every response. The packaged template raised no alerts. Seeding the unlinked read-only routes also showed `/sample/ledger/{correlationId}` failing with `500` because SQLite cannot order `DateTimeOffset` columns; the sample now applies the host-owned SQLite conversion the EF Core package documents. No dispositions were needed.
3. **Bounded active scans** were added for both targets. The plain sample's `/sample/decision` signs and appends one record to the run-scoped SQLite file and in-memory ledger on every request, so the active scan uses a separate `plain-sample-active` context that excludes it and the route is never attacked. ZAP treats a path excluded by any context as out of scope for the whole session, and with in-scope-only passive scanning that exclusion also removed the route's passive analysis and the canary (run 46223212222). The plain plan therefore sets `scanOnlyInScope: false`, so passive analysis still covers the route; only loopback URLs are requested, and the gate fails on any other origin. The packaged template's governed routes deny every request with `403`, but each denial, including each attack request, still adds one receipt to the template's in-memory audit ledger, which has no size limit. That growth is limited by the same 5-minute, 2-thread active-scan bound (the active phase took about 8 seconds in run 46250762303) and by the 512 MiB heap ceiling, nothing is persisted, and the ledger is discarded when the job stops the host. The template therefore keeps one context with in-scope-only passive scanning, so its governed routes stay under active test.
4. **Controlled regression proof.** A temporary change made the plain sample's `/` return an HTML page without security headers. The gate failed on the resulting unsuppressed Medium alerts, and the change was then removed. The pull request for #986 records the failing and passing runs. The gate's self-test keeps proving the threshold logic on every run.
5. **Enforcement.** The job now fails on any unsuppressed Medium or High alert, whether or not it appeared in the baseline, (`DAST_FAIL_ON_RISK: Medium` in `.github/workflows/ci.yml`).

## Triage

When the gate fails:

1. Download the target's `asi-backbone-dast-*` artifact and open `zap-report.html`. Check `zap-urls.txt` and the summary for scope violations first; any foreign origin is a scanner-boundary defect.
2. Reproduce the request against a local target (below) and decide whether the alert is a defect in the sample, the template, or an AsiBackbone package.
3. Fix defects. Only when the behavior is intended or the rule is demonstrably wrong, add one narrow disposition with a rationale, owner, review date, and review condition, and have a maintainer review it.
4. Treat report contents as potentially sensitive until reviewed. Do not paste exploit detail into public issues; follow `SECURITY.md` for anything that may affect consumers.

## Local reproduction

Local scanning requires Linux or WSL with Docker, Bash, PowerShell 7, the SDK selected by `global.json`, and a populated `artifacts/packages` directory. The official stable image is pinned to the same digest used by CI:

```bash
ZAP_IMAGE='ghcr.io/zaproxy/zaproxy:stable@sha256:9624669db72f54d86c4b46a7064518bd9bf79d8c61a4c31befa9923489f328af'
```

Validate the plans, the gate, and the dispositions before starting a target:

```powershell
./scripts/Validate-DastPlans.ps1 -SelfTest
./scripts/Validate-DastPlans.ps1
./scripts/Test-DastAlertGate.ps1 -SelfTest
./scripts/Test-DastAlertGate.ps1 -ValidateDispositionsOnly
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
bash eng/dast/run-zap-plan.sh .zap/plain-sample.yaml http://127.0.0.1:5081 plain-sample "$ZAP_IMAGE" Medium
```

To reproduce the packaged-template target, first populate `artifacts/packages` using the repository's normal Release pack process, then run:

```bash
bash eng/dast/prepare-packaged-template.sh artifacts/packages /tmp/asi-backbone-dast-template
ASPNETCORE_ENVIRONMENT=Development \
ASPNETCORE_URLS=http://127.0.0.1:5082 \
dotnet run --project /tmp/asi-backbone-dast-template/AsiBackboneDastTemplate/AsiBackboneDastTemplate.csproj --configuration Release --no-build --no-restore --no-launch-profile
```

```bash
bash eng/dast/run-zap-plan.sh .zap/packaged-template.yaml http://127.0.0.1:5082 packaged-template "$ZAP_IMAGE" Medium
```

Stop both hosts and delete `/tmp/asibackbone-dast-sample.db` and `/tmp/asi-backbone-dast-template` afterwards. Reports are written beneath `artifacts/dast/<target>/`. Review them for unexpected origins, sensitive data, and alert ownership before sharing their contents.

## References

- [Organization decision: staged OWASP ZAP DAST baseline](https://github.com/orgs/AsiBackbone/discussions/73)
- [Implementation issue #986](https://github.com/AsiBackbone/AsiBackbone/issues/986)
- [ZAP Docker images](https://www.zaproxy.org/docs/docker/about/)
- [ZAP Automation Framework](https://www.zaproxy.org/docs/automate/automation-framework/)
