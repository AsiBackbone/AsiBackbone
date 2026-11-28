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

    $activeScanPattern = '(?im)^[^#\r\n]*\bactiveScan\b'
    if ($Text -match $activeScanPattern) {
        $errors.Add("$Name must remain passive and must not define an activeScan job.")
    }

    if ($Text -match 'https?://') {
        $errors.Add("$Name contains a literal URL; targets must use TARGET_URL.")
    }

    $jobPattern = '(?ms)^[ ]{2}-[ ]+type:[ ]*(?<type>[A-Za-z][A-Za-z0-9-]*)[ ]*(?:#[^\r\n]*)?\r?\n(?<body>.*?)(?=^[ ]{2}-[ ]+type:|\z)'
    $jobs = @([regex]::Matches($Text, $jobPattern) | ForEach-Object {
        [pscustomobject]@{
            Type = $_.Groups['type'].Value
            Body = $_.Groups['body'].Value
        }
    })

    $typeDeclarationCount = [regex]::Matches(
        $Text,
        '(?im)^[^#\r\n]*["'']?type["'']?[ \t]*:'
    ).Count
    if ($typeDeclarationCount -ne $jobs.Count) {
        $errors.Add("$Name must express every job as a canonical block-style type declaration.")
    }

    foreach ($expectedJob in @(
        @{ Type = 'passiveScan-config'; Count = 1 },
        @{ Type = 'spider'; Count = 1 },
        @{ Type = 'passiveScan-wait'; Count = 1 },
        @{ Type = 'report'; Count = 2 }
    )) {
        $actualCount = @($jobs | Where-Object Type -EQ $expectedJob.Type).Count
        if ($actualCount -ne $expectedJob.Count) {
            $errors.Add("$Name must define exactly $($expectedJob.Count) canonical $($expectedJob.Type) job(s); found $actualCount.")
        }
    }

    $passiveConfig = @($jobs | Where-Object Type -EQ 'passiveScan-config')
    if ($passiveConfig.Count -eq 1 -and
        $passiveConfig[0].Body -notmatch '(?m)^[ \t]+scanOnlyInScope:[ \t]*true[ \t]*(?:#.*)?$') {
        $errors.Add("$Name passiveScan-config must set scanOnlyInScope to true.")
    }

    foreach ($boundedType in @('spider', 'passiveScan-wait')) {
        $boundedJobs = @($jobs | Where-Object Type -EQ $boundedType)
        if ($boundedJobs.Count -ne 1) {
            continue
        }

        $durationMatch = [regex]::Match(
            $boundedJobs[0].Body,
            '(?m)^[ \t]+maxDuration:[ \t]*(?<duration>[0-9]+)[ \t]*(?:#.*)?$'
        )
        if (-not $durationMatch.Success) {
            $errors.Add("$Name $boundedType job must define a bounded numeric maxDuration.")
            continue
        }

        $duration = [int] $durationMatch.Groups['duration'].Value
        if ($duration -lt 1 -or $duration -gt 5) {
            $errors.Add("$Name $boundedType maxDuration must be between 1 and 5 minutes; found $duration.")
        }
    }

    $reportJobs = @($jobs | Where-Object Type -EQ 'report')
    if ($reportJobs.Count -eq 2) {
        $templates = @($reportJobs | ForEach-Object {
            $templateMatch = [regex]::Match(
                $_.Body,
                '(?m)^[ \t]+template:[ \t]*(?<template>traditional-(?:json|html))[ \t]*(?:#.*)?$'
            )
            if ($templateMatch.Success) {
                $templateMatch.Groups['template'].Value
            }
        })

        foreach ($requiredTemplate in @('traditional-json', 'traditional-html')) {
            if (@($templates | Where-Object { $_ -eq $requiredTemplate }).Count -ne 1) {
                $errors.Add("$Name must define exactly one $requiredTemplate report job.")
            }
        }

        foreach ($reportJob in $reportJobs) {
            if ($reportJob.Body -notmatch '(?m)^[ \t]+reportDir:[ \t]*["'']?/zap/wrk/artifacts/dast/\$\{REPORT_SLUG\}["'']?[ \t]*(?:#.*)?$') {
                $errors.Add("$Name report jobs must write beneath the target-specific DAST report directory.")
            }
        }
    }

    return $errors
}

if ($SelfTest) {
    $valid = @'
env:
  contexts:
    - name: self-test
      urls: ["${TARGET_URL}"]
jobs:
  - type: passiveScan-config
    parameters:
      scanOnlyInScope: true
  - type: spider
    parameters:
      maxDuration: 1
  - type: passiveScan-wait
    parameters:
      maxDuration: 1
  - type: report
    parameters:
      template: traditional-json
      reportDir: /zap/wrk/artifacts/dast/${REPORT_SLUG}
  - type: report
    parameters:
      template: traditional-html
      reportDir: /zap/wrk/artifacts/dast/${REPORT_SLUG}
'@

    if ((Get-PlanPolicyErrors -Text $valid -Name 'valid').Count -ne 0) {
        throw 'DAST plan validator self-test rejected the valid fixture.'
    }

    foreach ($activeValue in @('activeScan', '"activeScan"', "'activeScan'")) {
        $active = "$valid`n  - type: $activeValue"
        if (-not ((Get-PlanPolicyErrors -Text $active -Name 'active') -match 'must remain passive')) {
            throw "DAST plan validator self-test did not reject active scanning value: $activeValue"
        }
    }

    $flowActive = "$valid`n  - { type: activeScan }"
    if (-not ((Get-PlanPolicyErrors -Text $flowActive -Name 'flow-active') -match 'must remain passive')) {
        throw 'DAST plan validator self-test did not reject flow-style active scanning.'
    }

    $escapedActive = "$valid`n  - type: `"active\u0053can`""
    if (-not ((Get-PlanPolicyErrors -Text $escapedActive -Name 'escaped-active') -match 'canonical block-style')) {
        throw 'DAST plan validator self-test did not reject an escaped active-scan job type.'
    }

    $commentedActive = "$valid`n# type: activeScan remains prohibited"
    if ((Get-PlanPolicyErrors -Text $commentedActive -Name 'commented-active').Count -ne 0) {
        throw 'DAST plan validator self-test treated a comment as an active-scan job.'
    }

    $durationPattern = [regex]::new('(?m)^      maxDuration: 1\r?\n')
    $missingDuration = $durationPattern.Replace($valid, '', 1)
    if (-not ((Get-PlanPolicyErrors -Text $missingDuration -Name 'missing-duration') -match 'bounded numeric maxDuration')) {
        throw 'DAST plan validator self-test did not reject a missing job duration.'
    }

    $nonNumericDuration = $valid.Replace('maxDuration: 1', 'maxDuration: unlimited')
    if (-not ((Get-PlanPolicyErrors -Text $nonNumericDuration -Name 'non-numeric-duration') -match 'bounded numeric maxDuration')) {
        throw 'DAST plan validator self-test did not reject a non-numeric job duration.'
    }

    $excessiveDuration = $valid.Replace('maxDuration: 1', 'maxDuration: 6')
    if (-not ((Get-PlanPolicyErrors -Text $excessiveDuration -Name 'excessive-duration') -match 'between 1 and 5')) {
        throw 'DAST plan validator self-test did not reject an excessive job duration.'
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
