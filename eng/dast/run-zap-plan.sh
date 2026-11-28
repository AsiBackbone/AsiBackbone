#!/usr/bin/env bash
set -euo pipefail

if [ "$#" -ne 4 ]; then
  echo "Usage: $0 <plan-path> <target-url> <report-slug> <zaproxy-image@sha256:digest>" >&2
  exit 2
fi

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"
plan_path="$1"
target_url="$2"
report_slug="$3"
zap_image="$4"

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

if [[ ! "$report_slug" =~ ^[a-z0-9-]+$ ]]; then
  echo "Report slug contains unsupported characters: $report_slug" >&2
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

set +e
docker run --rm \
  --network host \
  --env TARGET_URL="$target_url" \
  --env REPORT_SLUG="$report_slug" \
  --volume "$repo_root:/zap/wrk:ro" \
  --volume "$output_dir:/zap/wrk/artifacts/dast/$report_slug:rw" \
  "$zap_image" \
  zap.sh -cmd -autorun "/zap/wrk/$relative_plan"
zap_exit=$?
set -e

# Automation Framework exit 2 means the report-only plan completed with
# warnings. Preserve those findings in the reports without making them a gate.
if [ "$zap_exit" -ne 0 ] && [ "$zap_exit" -ne 2 ]; then
  echo "ZAP failed with exit code $zap_exit." >&2
  exit "$zap_exit"
fi

json_report="$output_dir/zap-report.json"
html_report="$output_dir/zap-report.html"
if [ ! -s "$json_report" ] || [ ! -s "$html_report" ]; then
  echo "ZAP did not produce both required reports in $output_dir." >&2
  exit 1
fi

site_count="$(jq '.site | length' "$json_report")"
unexpected_origins="$(jq -r --arg target "$target_url" \
  '.site[]? | select(."@name" != $target) | ."@name"' "$json_report")"
if [ "$site_count" -ne 1 ] || [ -n "$unexpected_origins" ]; then
  echo "ZAP report contains a missing or unauthorized site origin." >&2
  jq -r '.site[]? | ."@name"' "$json_report" >&2
  exit 1
fi

total_alerts="$(jq '[.site[]?.alerts[]?] | length' "$json_report")"
high_alerts="$(jq '[.site[]?.alerts[]? | select((.riskcode | tonumber) == 3)] | length' "$json_report")"
medium_alerts="$(jq '[.site[]?.alerts[]? | select((.riskcode | tonumber) == 2)] | length' "$json_report")"
low_alerts="$(jq '[.site[]?.alerts[]? | select((.riskcode | tonumber) == 1)] | length' "$json_report")"
info_alerts="$(jq '[.site[]?.alerts[]? | select((.riskcode | tonumber) == 0)] | length' "$json_report")"

summary="### ZAP report-only baseline: $report_slug

| Alert level | Rule count |
| --- | ---: |
| High | $high_alerts |
| Medium | $medium_alerts |
| Low | $low_alerts |
| Informational | $info_alerts |
| **Total** | **$total_alerts** |

Target: \`$target_url\`
Image: \`$zap_image\`
Policy: report-only; alerts do not fail this job."

if [ -n "${GITHUB_STEP_SUMMARY:-}" ]; then
  printf '%s\n' "$summary" >> "$GITHUB_STEP_SUMMARY"
else
  printf '%s\n' "$summary"
fi
