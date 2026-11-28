[CmdletBinding()]
param(
    [switch] $SelfTest,
    [string] $PlanRoot = (Join-Path $PSScriptRoot '..\.zap')
)

$ErrorActionPreference = 'Stop'

function Get-PlanPolicyErrors {
    param(
        [Parameter(Mandatory)]
        [string] $Text,

        [Parameter(Mandatory)]
        [string] $Name
    )

    $errors = [System.Collections.Generic.List[string]]::new()

    if ($Text -notmatch '\$\{TARGET_URL\}') {
        $errors.Add("$Name must use the TARGET_URL environment variable.")
    }

    $activeScanPattern = '(?m)^\s*-?\s*type:\s*(?:"activeScan"|''activeScan''|activeScan)(?:\s*(?:#.*)?)$'
    if ($Text -match $activeScanPattern) {
        $errors.Add("$Name must remain passive and must not define an activeScan job.")
    }

    if ($Text -match 'https?://') {
        $errors.Add("$Name contains a literal URL; targets must use TARGET_URL.")
    }

    foreach ($required in @(
        'scanOnlyInScope: true',
        'type: spider',
        'maxDuration:',
        'type: passiveScan-wait',
        'template: traditional-json',
        'template: traditional-html',
        '/zap/wrk/artifacts/dast/${REPORT_SLUG}'
    )) {
        if (-not $Text.Contains($required, [StringComparison]::Ordinal)) {
            $errors.Add("$Name is missing required policy text: $required")
        }
    }

    return $errors
}

if ($SelfTest) {
    $valid = @'
urls: ["${TARGET_URL}"]
scanOnlyInScope: true
- type: spider
  maxDuration: 1
- type: passiveScan-wait
- type: report
  template: traditional-json
  reportDir: /zap/wrk/artifacts/dast/${REPORT_SLUG}
- type: report
  template: traditional-html
'@

    if ((Get-PlanPolicyErrors -Text $valid -Name 'valid').Count -ne 0) {
        throw 'DAST plan validator self-test rejected the valid fixture.'
    }

    foreach ($activeValue in @('activeScan', '"activeScan"', "'activeScan'")) {
        $active = "$valid`n- type: $activeValue"
        if (-not ((Get-PlanPolicyErrors -Text $active -Name 'active') -match 'must remain passive')) {
            throw "DAST plan validator self-test did not reject active scanning value: $activeValue"
        }
    }

    foreach ($externalUrl in @(
        'https://example.com',
        'https://127.0.0.1.evil.example',
        'https://127.0.0.1@evil.example'
    )) {
        $external = $valid.Replace('${TARGET_URL}', $externalUrl)
        if (-not ((Get-PlanPolicyErrors -Text $external -Name 'external') -match 'literal URL')) {
            throw "DAST plan validator self-test did not reject a literal target: $externalUrl"
        }
    }

    Write-Host 'DAST plan validator self-test passed.'
    return
}

$resolvedRoot = (Resolve-Path -LiteralPath $PlanRoot).Path
$requiredPlans = @('plain-sample.yaml', 'packaged-template.yaml')
$allErrors = [System.Collections.Generic.List[string]]::new()

foreach ($planName in $requiredPlans) {
    $planPath = Join-Path $resolvedRoot $planName
    if (-not (Test-Path -LiteralPath $planPath -PathType Leaf)) {
        $allErrors.Add("Required DAST plan is missing: $planName")
        continue
    }

    $text = Get-Content -Raw -LiteralPath $planPath
    foreach ($errorMessage in Get-PlanPolicyErrors -Text $text -Name $planName) {
        $allErrors.Add($errorMessage)
    }
}

$unexpectedPlans = @(Get-ChildItem -LiteralPath $resolvedRoot -File -Filter '*.yaml' |
    Where-Object Name -NotIn $requiredPlans)
foreach ($unexpectedPlan in $unexpectedPlans) {
    $allErrors.Add("Unreviewed DAST plan found: $($unexpectedPlan.Name)")
}

if ($allErrors.Count -gt 0) {
    $allErrors | ForEach-Object { Write-Error $_ }
    throw "DAST plan validation failed with $($allErrors.Count) error(s)."
}

Write-Host 'DAST plans satisfy the report-only loopback policy.'
