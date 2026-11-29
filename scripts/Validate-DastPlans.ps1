[CmdletBinding()]
param(
    [switch] $SelfTest,
    [string] $PlanRoot = (Join-Path $PSScriptRoot '..\.zap')
)

# Validates the checked-in OWASP ZAP Automation Framework plans for the disposable AsiBackbone DAST targets (#986).
#
# Each plan must stay loopback-only (TARGET_URL, no literal URLs), keep its reviewed exclusions, seed only GET requests
# including the passive-scan canary, bound discovery and passive analysis, and run exactly one time-bounded active scan
# whose policy turns every rule off except the reviewed allowlist. Out-of-band, state-changing, and other unreviewed
# active rules can therefore never be enabled by a plan edit alone.

$ErrorActionPreference = 'Stop'

$script:CanaryRequest = '${TARGET_URL}/sample/decision?password=zap-passive-canary'

# Reviewed active rules whose requests stay on the scanned origin. Anything else, including out-of-band rules such as
# Log4Shell (40043), Text4Shell (40047), SSRF (40046), XXE (90023), remote file inclusion (7), and persistent XSS
# (40014-40017), must stay off. Server-side code (90019), OS command (90020), and template (90035) injection stay off
# because the targets run unsandboxed on the CI runner.
$script:ApprovedActiveRules = @(
    '0', '6', '10045', '20019', '30001', '30002', '40003', '40008', '40009', '40012', '40018', '40028', '40029',
    '40032', '40034', '90024'
)

$script:RequiredExclusions = @{
    'plain-sample.yaml'      = @(
        '^${TARGET_URL_REGEX}/sample/ergonomic(?:[/?#].*)?$',
        '^${TARGET_URL_REGEX}/sample/acknowledgments(?:[/?#].*)?$'
    )
    'packaged-template.yaml' = @(
        '^${TARGET_URL_REGEX}/sample/minimal(?:[/?#].*)?$',
        '^${TARGET_URL_REGEX}/sample/controller(?:[/?#].*)?$'
    )
}

# Canonical job order. Reports and the URL export come last so they capture the active phase.
$script:JobOrder = @('passiveScan-config', 'requestor', 'spider', 'passiveScan-wait', 'activeScan', 'export', 'report', 'report')

function Get-BoundedValue {
    param(
        [Parameter(Mandatory)][string] $Body,
        [Parameter(Mandatory)][string] $Key
    )

    $match = [regex]::Match($Body, "(?m)^[ \t]+$([regex]::Escape($Key)):[ \t]*(?<value>[0-9]+)[ \t]*(?:#.*)?$")
    if (-not $match.Success) {
        return $null
    }

    return [int] $match.Groups['value'].Value
}

function Get-PlanPolicyErrors {
    param(
        [Parameter(Mandatory)]
        [string] $Text,

        [Parameter(Mandatory)]
        [string] $Name,

        [string[]] $RequiredExclusions = @()
    )

    $errors = [System.Collections.Generic.List[string]]::new()

    if ($Text -notmatch '\$\{TARGET_URL\}') {
        $errors.Add("$Name must use the TARGET_URL environment variable.")
    }

    if ($Text -match 'https?://') {
        $errors.Add("$Name contains a literal URL; targets must use TARGET_URL.")
    }

    $jobPattern = '(?ms)^[ ]{2}-[ ]+type:[ ]*(?<type>[A-Za-z][A-Za-z0-9-]*)[ ]*(?:#[^\r\n]*)?\r?\n(?<body>.*?)(?=^[ ]{2}-[ ]+type:|^[ ]{2}#|\z)'
    $jobs = @([regex]::Matches($Text, $jobPattern) | ForEach-Object {
        [pscustomobject]@{
            Type = $_.Groups['type'].Value
            Body = $_.Groups['body'].Value
        }
    })

    # Every type declaration must be a canonical block-style job, except the export job's own 'type: url' parameter.
    $typeDeclarationCount = [regex]::Matches($Text, '(?im)^[^#\r\n]*["'']?type["'']?[ \t]*:').Count
    $exportTypeCount = @($jobs | Where-Object { $_.Type -eq 'export' -and $_.Body -match '(?m)^[ ]{6}type:[ ]*url[ ]*$' }).Count
    if ($typeDeclarationCount -ne $jobs.Count + $exportTypeCount) {
        $errors.Add("$Name must express every job as a canonical block-style type declaration.")
    }

    $actualOrder = @($jobs | ForEach-Object Type)
    if (($actualOrder -join ',') -cne ($script:JobOrder -join ',')) {
        $errors.Add("$Name jobs must be exactly, in order: $($script:JobOrder -join ', '); found: $($actualOrder -join ', ').")
    }

    $contextMatch = [regex]::Match($Text, '(?m)^[ ]{4}-[ ]+name:[ ]*(?<name>[a-z0-9-]+)[ ]*$')
    $contextName = if ($contextMatch.Success) { $contextMatch.Groups['name'].Value } else { $null }
    if ($null -eq $contextName -or [regex]::Matches($Text, '(?m)^[ ]{4}-[ ]+name:').Count -ne 1) {
        $errors.Add("$Name must define exactly one context.")
    }

    if ($Text -notmatch '(?m)^[ ]{8}-[ ]+"\^\$\{TARGET_URL_REGEX\}\(\?:\[/\?#\]\.\*\)\?\$"[ ]*$') {
        $errors.Add("$Name includePaths must anchor the context to the regex-escaped TARGET_URL_REGEX origin.")
    }

    # TARGET_URL is a literal origin whose dots would be regex wildcards, so path patterns must use TARGET_URL_REGEX.
    if ($Text -match '(?m)^[ ]{8}-[ ]+"\^\$\{TARGET_URL\}') {
        $errors.Add("$Name include and exclude patterns must use the regex-escaped TARGET_URL_REGEX, not TARGET_URL.")
    }

    $includeCount = 0
    $includeSection = [regex]::Match($Text, '(?m)^[ ]{6}includePaths:[ ]*\r?\n(?<items>(?:[ ]{8}[^\r\n]*\r?\n)+)')
    if ($includeSection.Success) {
        $includeCount = [regex]::Matches($includeSection.Groups['items'].Value, '(?m)^[ ]{8}-[ ]').Count
    }

    if ($includeCount -ne 1) {
        $errors.Add("$Name must define exactly one includePaths entry.")
    }

    foreach ($exclusion in $RequiredExclusions) {
        $line = '(?m)^[ ]{8}-[ ]+"' + [regex]::Escape($exclusion) + '"[ ]*$'
        if ($Text -notmatch $line) {
            $errors.Add("$Name must keep the reviewed exclusion $exclusion.")
        }
    }

    $passiveConfig = @($jobs | Where-Object Type -EQ 'passiveScan-config')
    if ($passiveConfig.Count -eq 1 -and
        $passiveConfig[0].Body -notmatch '(?m)^[ \t]+scanOnlyInScope:[ \t]*true[ \t]*(?:#.*)?$') {
        $errors.Add("$Name passiveScan-config must set scanOnlyInScope to true.")
    }

    $requestor = @($jobs | Where-Object Type -EQ 'requestor')
    if ($requestor.Count -eq 1) {
        $urls = @([regex]::Matches($requestor[0].Body, '(?m)^[ \t]+-?[ \t]*url:[ \t]*(?<url>.+?)[ \t]*$') |
            ForEach-Object { $_.Groups['url'].Value.Trim('"', "'") })
        $methods = @([regex]::Matches($requestor[0].Body, '(?m)^[ \t]+method:[ \t]*(?<method>\S+)[ \t]*$') |
            ForEach-Object { $_.Groups['method'].Value })

        if ($urls.Count -eq 0 -or $urls.Count -ne $methods.Count -or @($methods | Where-Object { $_ -cne 'GET' }).Count -ne 0) {
            $errors.Add("$Name requestor must send only explicit GET requests.")
        }

        if (@($urls | Where-Object { -not $_.StartsWith('${TARGET_URL}/', [StringComparison]::Ordinal) }).Count -ne 0) {
            $errors.Add("$Name requestor URLs must start with `${TARGET_URL}/.")
        }

        if ($urls -cnotcontains $script:CanaryRequest) {
            $errors.Add("$Name requestor must send the passive-scan canary $($script:CanaryRequest).")
        }

        if ($requestor[0].Body -match '(?m)^[ \t]+(?:data|headers|httpVersion):') {
            $errors.Add("$Name requestor must not send bodies or custom headers.")
        }
    }

    foreach ($boundedType in @('spider', 'passiveScan-wait')) {
        $boundedJobs = @($jobs | Where-Object Type -EQ $boundedType)
        if ($boundedJobs.Count -ne 1) {
            continue
        }

        $duration = Get-BoundedValue -Body $boundedJobs[0].Body -Key 'maxDuration'
        if ($null -eq $duration) {
            $errors.Add("$Name $boundedType job must define a bounded numeric maxDuration.")
        }
        elseif ($duration -lt 1 -or $duration -gt 5) {
            $errors.Add("$Name $boundedType maxDuration must be between 1 and 5 minutes; found $duration.")
        }
    }

    $spider = @($jobs | Where-Object Type -EQ 'spider')
    if ($spider.Count -eq 1 -and $spider[0].Body -notmatch '(?m)^[ \t]+postForm:[ \t]*false[ \t]*(?:#.*)?$') {
        $errors.Add("$Name spider must set postForm to false.")
    }

    $active = @($jobs | Where-Object Type -EQ 'activeScan')
    if ($active.Count -eq 1) {
        $body = $active[0].Body

        if ($null -ne $contextName -and $body -notmatch "(?m)^[ \t]+context:[ \t]*$([regex]::Escape($contextName))[ \t]*$") {
            $errors.Add("$Name activeScan must target the plan's own context.")
        }

        foreach ($bound in @(
                @{ Key = 'maxScanDurationInMins'; Min = 1; Max = 5 },
                @{ Key = 'maxRuleDurationInMins'; Min = 1; Max = 2 },
                @{ Key = 'threadPerHost'; Min = 1; Max = 2 })) {
            $value = Get-BoundedValue -Body $body -Key $bound.Key
            if ($null -eq $value -or $value -lt $bound.Min -or $value -gt $bound.Max) {
                $errors.Add("$Name activeScan $($bound.Key) must be between $($bound.Min) and $($bound.Max).")
            }
        }

        foreach ($flag in @('addQueryParam', 'handleAntiCSRFTokens', 'scanHeadersAllRequests')) {
            if ($body -notmatch "(?m)^[ \t]+$($flag):[ \t]*false[ \t]*(?:#.*)?$") {
                $errors.Add("$Name activeScan must set $flag to false.")
            }
        }

        if ($body -match '(?m)^[ \t]+(?:policy|user):') {
            $errors.Add("$Name activeScan must use its inline policyDefinition and no user.")
        }

        if ($body -notmatch '(?m)^[ \t]+defaultThreshold:[ \t]*"off"[ \t]*(?:#.*)?$') {
            $errors.Add("$Name activeScan policyDefinition must set defaultThreshold to `"off`" so only allowlisted rules run.")
        }

        $ruleIds = @([regex]::Matches($body, '(?m)^[ \t]+-[ \t]+id:[ \t]*(?<id>\S+)[ \t]*$') | ForEach-Object { $_.Groups['id'].Value })
        if ($ruleIds.Count -eq 0) {
            $errors.Add("$Name activeScan must list its allowlisted rules.")
        }

        foreach ($ruleId in $ruleIds) {
            if ($script:ApprovedActiveRules -cnotcontains $ruleId) {
                $errors.Add("$Name activeScan enables unreviewed rule $ruleId.")
            }
        }

        if (@($ruleIds | Group-Object | Where-Object Count -GT 1).Count -ne 0) {
            $errors.Add("$Name activeScan lists a rule more than once.")
        }

        $ruleIdLineCount = [regex]::Matches($body, '(?im)^[^#\r\n]*\bid[ \t]*:').Count
        if ($ruleIdLineCount -ne $ruleIds.Count) {
            $errors.Add("$Name activeScan rules must be canonical block-style entries.")
        }
    }

    $export = @($jobs | Where-Object Type -EQ 'export')
    if ($export.Count -eq 1) {
        if ($export[0].Body -notmatch '(?m)^[ \t]+source:[ \t]*all[ \t]*$' -or
            $export[0].Body -notmatch '(?m)^[ \t]+fileName:[ \t]*"?/zap/wrk/artifacts/dast/\$\{REPORT_SLUG\}/zap-urls\.txt"?[ \t]*$') {
            $errors.Add("$Name export must write every session URL to the target-specific zap-urls.txt.")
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
    $exclusion = '^${TARGET_URL_REGEX}/sample/consequential(?:[/?#].*)?$'
    $valid = @'
env:
  contexts:
    - name: self-test
      urls:
        - "${TARGET_URL}/"
      includePaths:
        - "^${TARGET_URL_REGEX}(?:[/?#].*)?$"
      excludePaths:
        - "^${TARGET_URL_REGEX}/sample/consequential(?:[/?#].*)?$"
jobs:
  - type: passiveScan-config
    parameters:
      scanOnlyInScope: true
  - type: requestor
    requests:
      - url: "${TARGET_URL}/sample/decision?password=zap-passive-canary"
        method: GET
  - type: spider
    parameters:
      context: self-test
      maxDuration: 1
      postForm: false
  - type: passiveScan-wait
    parameters:
      maxDuration: 1
  - type: activeScan
    parameters:
      context: self-test
      maxScanDurationInMins: 5
      maxRuleDurationInMins: 1
      threadPerHost: 2
      addQueryParam: false
      handleAntiCSRFTokens: false
      scanHeadersAllRequests: false
    policyDefinition:
      defaultStrength: low
      defaultThreshold: "off"
      rules:
        - id: 40012
          threshold: medium
  - type: export
    parameters:
      type: url
      source: all
      fileName: "/zap/wrk/artifacts/dast/${REPORT_SLUG}/zap-urls.txt"
  - type: report
    parameters:
      template: traditional-json
      reportDir: /zap/wrk/artifacts/dast/${REPORT_SLUG}
  - type: report
    parameters:
      template: traditional-html
      reportDir: /zap/wrk/artifacts/dast/${REPORT_SLUG}
'@

    function Test-Rejects {
        param([string] $Text, [string] $Expected, [string] $Message)
        $result = @(Get-PlanPolicyErrors -Text $Text -Name 'fixture' -RequiredExclusions @($exclusion))
        if (-not ($result -match $Expected)) {
            throw "DAST plan validator self-test did not reject $Message. Errors: $($result -join ' | ')"
        }
    }

    $validErrors = @(Get-PlanPolicyErrors -Text $valid -Name 'valid' -RequiredExclusions @($exclusion))
    if ($validErrors.Count -ne 0) {
        throw "DAST plan validator self-test rejected the valid fixture: $($validErrors -join ' | ')"
    }

    $commented = $valid.Replace('  - type: passiveScan-wait', "  # type: activeScan for a comment only`n  - type: passiveScan-wait")
    if (@(Get-PlanPolicyErrors -Text $commented -Name 'commented' -RequiredExclusions @($exclusion)).Count -ne 0) {
        throw 'DAST plan validator self-test treated a comment as a job.'
    }

    $activeBlock = [regex]::Match($valid, '(?ms)^  - type: activeScan.*?(?=^  - type: export)').Value
    Test-Rejects ($valid.Replace('  - type: export', $activeBlock + '  - type: export')) 'exactly, in order' 'a second active scan'
    Test-Rejects ($valid.Replace($activeBlock, '')) 'exactly, in order' 'a missing active scan'
    Test-Rejects ($valid + "`n  - { type: activeScan }") 'canonical block-style' 'a flow-style active scan'
    Test-Rejects ($valid + "`n  - type: `"activeScan`"") 'canonical block-style' 'an escaped job type'
    Test-Rejects ($valid.Replace('defaultThreshold: "off"', 'defaultThreshold: medium')) 'defaultThreshold' 'an active policy that enables every rule'
    Test-Rejects ($valid.Replace('defaultThreshold: "off"', 'defaultThreshold: off')) 'defaultThreshold' 'an unquoted off threshold that YAML reads as false'
    foreach ($rule in @('40043', '40047', '40046', '90023', '7', '40014', '90019', '90020', '90035')) {
        Test-Rejects ($valid.Replace('- id: 40012', "- id: $rule")) "unreviewed rule $rule" "unreviewed active rule $rule"
    }
    Test-Rejects ($valid.Replace("        - id: 40012`n", "        - id: 40012`n        - id: 40012`n")) 'more than once' 'a duplicated rule'
    Test-Rejects ($valid.Replace('        - id: 40012', '        - { id: 40043 }')) 'allowlisted rules|canonical block-style' 'a flow-style rule'
    Test-Rejects ($valid.Replace('maxScanDurationInMins: 5', 'maxScanDurationInMins: 30')) 'maxScanDurationInMins' 'an unbounded active scan'
    Test-Rejects ($valid.Replace("      maxScanDurationInMins: 5`n", '')) 'maxScanDurationInMins' 'a missing active-scan bound'
    Test-Rejects ($valid.Replace('maxRuleDurationInMins: 1', 'maxRuleDurationInMins: 0')) 'maxRuleDurationInMins' 'an unbounded rule duration'
    Test-Rejects ($valid.Replace('threadPerHost: 2', 'threadPerHost: 10')) 'threadPerHost' 'excessive active-scan concurrency'
    Test-Rejects ($valid.Replace('addQueryParam: false', 'addQueryParam: true')) 'addQueryParam' 'added query parameters'
    Test-Rejects ($valid.Replace('      context: self-test' + "`n      maxScanDurationInMins", '      context: other' + "`n      maxScanDurationInMins")) "own context" 'an active scan of another context'
    Test-Rejects ($valid.Replace('    policyDefinition:', "      policy: Default Policy`n    policyDefinition:")) 'inline policyDefinition' 'a named policy'
    Test-Rejects ($valid.Replace('        method: GET', '        method: POST')) 'only explicit GET' 'a POST seed request'
    Test-Rejects ($valid.Replace('        method: GET', "        method: GET`n        data: a=b")) 'bodies or custom headers' 'a seed request body'
    Test-Rejects ($valid.Replace('?password=zap-passive-canary', '')) 'passive-scan canary' 'a missing canary'
    Test-Rejects ($valid.Replace('- url: "${TARGET_URL}/', '- url: "${OTHER_URL}/')) 'start with' 'a seed outside TARGET_URL'
    Test-Rejects ($valid.Replace('postForm: false', 'postForm: true')) 'postForm' 'spider form submission'
    Test-Rejects ($valid.Replace("        - `"$exclusion`"`n", '')) 'reviewed exclusion' 'a dropped exclusion'
    Test-Rejects ($valid.Replace('"^${TARGET_URL_REGEX}(?:[/?#].*)?$"', '"${TARGET_URL_REGEX}.*"')) 'anchor' 'an unanchored include path'
    Test-Rejects ($valid.Replace('"^${TARGET_URL_REGEX}(?:[/?#].*)?$"', '"^${TARGET_URL}(?:[/?#].*)?$"')) 'regex-escaped' 'an include path with unescaped origin dots'
    Test-Rejects ($valid.Replace('"^${TARGET_URL_REGEX}/sample/consequential', '"^${TARGET_URL}/sample/consequential')) 'regex-escaped' 'an exclusion with unescaped origin dots'
    Test-Rejects ($valid.Replace("      excludePaths:", "        - `".*`"`n      excludePaths:")) 'exactly one includePaths' 'a broad extra include path'
    Test-Rejects ($valid.Replace('source: all', 'source: inscope')) 'export' 'an export limited to scope'
    Test-Rejects ($valid.Replace('scanOnlyInScope: true', 'scanOnlyInScope: false')) 'scanOnlyInScope' 'out-of-scope passive scanning'

    $spiderDuration = [regex]::new('(?m)^      maxDuration: 1\r?\n')
    Test-Rejects ($spiderDuration.Replace($valid, '', 1)) 'bounded numeric maxDuration' 'a missing job duration'
    Test-Rejects ($valid.Replace('maxDuration: 1', 'maxDuration: unlimited')) 'bounded numeric maxDuration' 'a non-numeric job duration'
    Test-Rejects ($valid.Replace('maxDuration: 1', 'maxDuration: 6')) 'between 1 and 5' 'an excessive job duration'

    foreach ($externalUrl in @('https://example.com', 'https://127.0.0.1.evil.example', 'https://127.0.0.1@evil.example')) {
        Test-Rejects ($valid.Replace('${TARGET_URL}', $externalUrl)) 'literal URL' "a literal target $externalUrl"
    }

    Write-Host 'DAST plan validator self-test passed.'
    return
}

$resolvedRoot = (Resolve-Path -LiteralPath $PlanRoot).Path
$requiredPlans = @($script:RequiredExclusions.Keys | Sort-Object)
$allErrors = [System.Collections.Generic.List[string]]::new()

foreach ($planName in $requiredPlans) {
    $planPath = Join-Path $resolvedRoot $planName
    if (-not (Test-Path -LiteralPath $planPath -PathType Leaf)) {
        $allErrors.Add("Required DAST plan is missing: $planName")
        continue
    }

    $text = Get-Content -Raw -LiteralPath $planPath
    foreach ($errorMessage in Get-PlanPolicyErrors -Text $text -Name $planName -RequiredExclusions $script:RequiredExclusions[$planName]) {
        $allErrors.Add($errorMessage)
    }
}

$unexpectedPlans = @(Get-ChildItem -LiteralPath $resolvedRoot -File -Filter '*.yaml' |
    Where-Object Name -NotIn $requiredPlans)
foreach ($unexpectedPlan in $unexpectedPlans) {
    $allErrors.Add("Unreviewed DAST plan found: $($unexpectedPlan.Name)")
}

if ($allErrors.Count -gt 0) {
    $allErrors | ForEach-Object { Write-Error $_ -ErrorAction Continue }
    throw "DAST plan validation failed with $($allErrors.Count) error(s)."
}

Write-Host 'DAST plans satisfy the loopback, exclusion, and bounded active-scan policy.'
