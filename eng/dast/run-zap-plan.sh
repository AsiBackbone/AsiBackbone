#!/usr/bin/env bash
set -euo pipefail

if [ "$#" -ne 5 ]; then
  echo "Usage: $0 <plan-path> <target-url> <report-slug> <zaproxy-image@sha256:digest> <fail-on-risk>" >&2
  exit 2
fi

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
plan_path="$1"
target_url="$2"
report_slug="$3"
zap_image="$4"
fail_on_risk="$5"

if [[ "$plan_path" = /* ]]; then
  absolute_plan="$plan_path"
else
  absolute_plan="$repo_root/$plan_path"
fi

if [ ! -f "$absolute_plan" ]; then
  echo "ZAP plan was not found: $absolute_plan" >&2
  exit 1
fi

if [[ ! "$target_url" =~ ^http://127\.0\.0\.1:[0-9]+$ ]]; then
  echo "DAST targets must be explicit HTTP loopback origins: $target_url" >&2
  exit 1
fi

# The report slug doubles as the disposition target name, so only the two reviewed targets are accepted.
if [ "$report_slug" != "plain-sample" ] && [ "$report_slug" != "packaged-template" ]; then
  echo "Report slug must name a reviewed DAST target: $report_slug" >&2
  exit 1
fi

# Each target has exactly one reviewed plan, so a plan can never run under another target's label (and therefore
# another target's dispositions and reports).
expected_plan="$repo_root/.zap/$report_slug.yaml"
if [ "$(realpath -- "$absolute_plan")" != "$(realpath -- "$expected_plan")" ]; then
  echo "Target $report_slug must use its reviewed plan .zap/$report_slug.yaml, not $plan_path." >&2
  exit 1
fi

# Stage 5 of #986 enforces Medium and High alerts. A higher threshold would let Medium alerts pass, so the CI runner
# accepts only Medium; Test-DastAlertGate.ps1 keeps other thresholds for local triage only.
if [ "$fail_on_risk" != "Medium" ]; then
  echo "Alert gate threshold must be Medium: $fail_on_risk" >&2
  exit 1
fi

if [[ ! "$zap_image" =~ ^ghcr\.io/zaproxy/zaproxy:stable@sha256:[a-f0-9]{64}$ ]]; then
  echo "ZAP image must be the digest-pinned official stable GHCR image." >&2
  exit 1
fi

relative_plan="${absolute_plan#"$repo_root"/}"
if [ "$relative_plan" = "$absolute_plan" ]; then
  echo "ZAP plan must be inside the repository." >&2
  exit 1
fi

output_dir="$repo_root/artifacts/dast/$report_slug"
mkdir -p "$output_dir"
chmod 0777 "$output_dir"
# Never let a previous run's outputs stand in for this scan's results.
rm -f -- "$output_dir/zap-report.json" "$output_dir/zap-report.html" "$output_dir/zap-urls.txt"

# Plans use TARGET_URL_REGEX in include/exclude patterns so the dots in the
# already-validated loopback origin match only literal dots.
# sed is used because Bash pattern-substitution quoting differs between versions.
target_url_regex="$(printf '%s' "$target_url" | sed 's/[.]/\\./g')"
if [[ ! "$target_url_regex" =~ ^http://127\\\.0\\\.0\\\.1:[0-9]+$ ]]; then
  echo "Failed to regex-escape the DAST target origin: $target_url_regex" >&2
  exit 1
fi

# A fixed per-target name lets the workflow's unconditional cleanup remove the container even when this step is timed
# out or cancelled: that kills the docker client, but the daemon keeps the container running (proved in #986's
# close-out run 46262555001). A stale container from an earlier attempt is removed first.
container_name="asi-backbone-dast-$report_slug"
docker rm --force "$container_name" > /dev/null 2>&1 || true

set +e
# Resource ceilings for the scanner container, so a misbehaving scan cannot exhaust the runner while the job timeout
# runs out. The plans' own duration and thread bounds remain the primary limit.
docker run --rm \
  --name "$container_name" \
  --memory 4g \
  --memory-swap 4g \
  --cpus 2 \
  --pids-limit 1024 \
  --network host \
  --env TARGET_URL="$target_url" \
  --env TARGET_URL_REGEX="$target_url_regex" \
  --env REPORT_SLUG="$report_slug" \
  --volume "$repo_root:/zap/wrk:ro" \
  --volume "$output_dir:/zap/wrk/artifacts/dast/$report_slug:rw" \
  "$zap_image" \
  zap.sh -cmd -autorun "/zap/wrk/$relative_plan"
zap_exit=$?
set -e

# Automation Framework exit 2 means the plan completed with warnings. Alerts are
# evaluated by the reviewed gate below rather than by ZAP's own exit status.
if [ "$zap_exit" -ne 0 ] && [ "$zap_exit" -ne 2 ]; then
  echo "ZAP failed with exit code $zap_exit." >&2
  exit "$zap_exit"
fi

json_report="$output_dir/zap-report.json"
html_report="$output_dir/zap-report.html"
url_list="$output_dir/zap-urls.txt"
if [ ! -s "$json_report" ] || [ ! -s "$html_report" ] || [ ! -s "$url_list" ]; then
  echo "ZAP did not produce the JSON report, HTML report, and URL export in $output_dir." >&2
  exit 1
fi

# Enforces the loopback scope guard, the passive-scan canary, reviewed dispositions,
# and the alert threshold, and writes the job summary.
pwsh -NoLogo -NoProfile -NonInteractive -File "$repo_root/scripts/Test-DastAlertGate.ps1" \
  -ReportPath "$json_report" \
  -UrlListPath "$url_list" \
  -TargetUrl "$target_url" \
  -Target "$report_slug" \
  -DispositionsPath "$repo_root/.zap/alert-dispositions.json" \
  -FailOnRisk "$fail_on_risk"
