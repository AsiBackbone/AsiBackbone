[CmdletBinding()]
param(
    [string] $ReportPath,

    [string] $UrlListPath,

    [string] $TargetUrl,

    [ValidateSet('', 'plain-sample', 'packaged-template')]
    [string] $Target = '',

    [string] $DispositionsPath = (Join-Path $PSScriptRoot '..\.zap\alert-dispositions.json'),

    [ValidateSet('None', 'Low', 'Medium', 'High')]
    [string] $FailOnRisk = 'Medium',

    [string] $CanaryPath = '/sample/decision?password=zap-passive-canary',

    [ValidatePattern('^[0-9]+$')]
    [string] $CanaryPluginId = '10024',

    [string] $SummaryPath = $env:GITHUB_STEP_SUMMARY,

    [switch] $ValidateDispositionsOnly,

    [switch] $SelfTest
)

# Evaluates an OWASP ZAP traditional-json report for one disposable AsiBackbone DAST target (#986).
#
# The script fails when:
# - the report is missing or malformed;
# - the report sites, alert instances, or exported URL list contain any URL outside the loopback target origin;
# - the passive-scan canary alert is missing, so a scanner that analyzed nothing cannot look clean; or
# - an alert at or above -FailOnRisk has an instance that no in-force reviewed disposition covers.
#
# Dispositions live in .zap/alert-dispositions.json. Each one names one rule, one target, one anchored path pattern
# relative to the ephemeral origin, a classification, a rationale, an owner, a review-by date, and a review condition.
# Optional confidence and empty-evidence conditions must match the corresponding scanner fields exactly; missing fields
# cannot establish a match.
# Defects are fixed, never dispositioned. An entry past its review-by date suppresses nothing, and no entry may match the
# canary path.

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$script:Targets = @('plain-sample', 'packaged-template')
$script:DispositionKinds = @('acceptable-behavior', 'scanner-limitation', 'out-of-scope')
$script:RequiredDispositionFields = @('pluginId', 'target', 'pathPattern', 'disposition', 'rationale', 'owner', 'reviewBy', 'reviewCondition')
$script:OptionalDispositionFields = @('confidence', 'evidenceCondition')
$script:DispositionFields = @($script:RequiredDispositionFields + $script:OptionalDispositionFields)
$script:RiskNames = [ordered]@{ '3' = 'High'; '2' = 'Medium'; '1' = 'Low'; '0' = 'Informational' }
$script:RiskCodes = @{ 'None' = [int]::MaxValue; 'Low' = 1; 'Medium' = 2; 'High' = 3 }
$script:ConfidenceNames = [ordered]@{ '0' = 'False Positive'; '1' = 'Low'; '2' = 'Medium'; '3' = 'High'; '4' = 'Confirmed' }
$script:ConfidenceValues = @($script:ConfidenceNames.Values)
$script:MaxReviewDays = 180

function ConvertTo-MarkdownText {
    param([AllowEmptyString()][string] $Text)

    $escaped = [regex]::Replace(($Text -replace '[\r\n]+', ' '), '([\\`*_{}\[\]()#+\-.!|>])', '\$1')
    return [Net.WebUtility]::HtmlEncode($escaped)
}

function Get-SafeUrlDisplay {
    param([AllowEmptyString()][string] $Url)

    if ([string]::IsNullOrWhiteSpace($Url)) {
        return '(missing URL)'
    }

    $uri = $null
    if ([uri]::TryCreate($Url.Trim(), [UriKind]::Absolute, [ref] $uri)) {
        $authority = if ($uri.IsDefaultPort) { $uri.Host } else { "$($uri.Host):$($uri.Port)" }
        $path = if ($uri.AbsolutePath -ceq '/') { '/' } else { '/<path-redacted>' }
        return "$($uri.Scheme)://$authority$path" + $(if ([string]::IsNullOrEmpty($uri.Query)) { '' } else { '?<redacted>' })
    }

    return '(invalid URL redacted)'
}

function Get-SafeDispositionScope {
    param([Parameter(Mandatory)][string] $Pattern)

    $queryStart = $Pattern.IndexOf('\?', [StringComparison]::Ordinal)
    if ($queryStart -lt 0) {
        return $Pattern
    }

    return $Pattern.Substring(0, $queryStart) + '$ (query constrained; values omitted)'
}

function Assert-LoopbackOrigin {
    param([Parameter(Mandatory)][string] $Origin)

    if ($Origin -notmatch '^http://127\.0\.0\.1:[0-9]{1,5}$') {
        throw "DAST target must be an explicit HTTP loopback origin: '$Origin'."
    }
}

function Get-OriginRelativePath {
    param(
        [AllowEmptyString()][string] $Url,
        [Parameter(Mandatory)][string] $Origin
    )

    # Returns the path and query after the origin, or $null when the URL is not on that exact origin. Scheme and host
    # compare case-insensitively; a different port, user-info, or a longer host never matches.
    if ([string]::IsNullOrWhiteSpace($Url)) {
        return $null
    }

    $trimmed = $Url.Trim()
    if ([string]::Equals($trimmed, $Origin, [StringComparison]::OrdinalIgnoreCase)) {
        return '/'
    }

    foreach ($separator in @('/', '?', '#')) {
        if ($trimmed.StartsWith($Origin + $separator, [StringComparison]::OrdinalIgnoreCase)) {
            $relative = $trimmed.Substring($Origin.Length)
            if (-not $relative.StartsWith('/')) {
                $relative = '/' + $relative
            }

            return $relative
        }
    }

    return $null
}

function Assert-UniqueJsonProperty {
    param(
        [Parameter(Mandatory)][string] $Json,
        [Parameter(Mandatory)][string] $Label
    )

    # ConvertFrom-Json keeps the last of two identical keys without error, so a repeated riskcode, pathPattern, or
    # reviewBy could silently replace the reviewed value. JsonDocument keeps every property, so duplicates (compared
    # case-insensitively, as PowerShell properties are) are rejected here before conversion.
    try {
        $document = [System.Text.Json.JsonDocument]::Parse($Json, [System.Text.Json.JsonDocumentOptions]@{ MaxDepth = 64 })
    }
    catch {
        throw "$Label is not valid JSON: $($_.Exception.Message)"
    }

    try {
        $pending = [System.Collections.Generic.Stack[object]]::new()
        $pending.Push([pscustomobject]@{ Element = $document.RootElement; Path = '$' })
        while ($pending.Count -gt 0) {
            $current = $pending.Pop()
            switch ($current.Element.ValueKind) {
                ([System.Text.Json.JsonValueKind]::Object) {
                    $seen = [System.Collections.Generic.HashSet[string]]::new([StringComparer]::OrdinalIgnoreCase)
                    foreach ($property in $current.Element.EnumerateObject()) {
                        $propertyPath = "$($current.Path).$($property.Name)"
                        if (-not $seen.Add($property.Name)) {
                            throw "$Label repeats property '$propertyPath'; duplicate JSON keys can replace reviewed values."
                        }

                        $pending.Push([pscustomobject]@{ Element = $property.Value; Path = $propertyPath })
                    }
                }
                ([System.Text.Json.JsonValueKind]::Array) {
                    $itemIndex = 0
                    foreach ($item in $current.Element.EnumerateArray()) {
                        $pending.Push([pscustomobject]@{ Element = $item; Path = "$($current.Path)[$itemIndex]" })
                        $itemIndex++
                    }
                }
            }
        }
    }
    finally {
        $document.Dispose()
    }
}

function ConvertTo-DispositionList {
    param(
        [Parameter(Mandatory)][string] $Json,
        [Parameter(Mandatory)][string] $Canary,
        [datetime] $Today = [datetime]::UtcNow.Date
    )

    Assert-UniqueJsonProperty -Json $Json -Label 'Alert dispositions file'

    try {
        $document = $Json | ConvertFrom-Json -Depth 16
    }
    catch {
        throw "Alert dispositions file is not valid JSON: $($_.Exception.Message)"
    }

    if ($document -isnot [System.Management.Automation.PSCustomObject] -or
        $null -eq $document.PSObject.Properties['dispositions']) {
        throw "Alert dispositions file must contain a 'dispositions' array."
    }

    foreach ($property in $document.PSObject.Properties) {
        if ($property.Name -cne 'dispositions') {
            throw "Alert dispositions file has unknown top-level field '$($property.Name)'."
        }
    }

    # Plain assignment keeps a one-element array from unrolling into its item.
    $entries = $document.PSObject.Properties['dispositions'].Value
    if ($entries -isnot [System.Array]) {
        throw "Alert dispositions file 'dispositions' must be a JSON array."
    }

    $breadthProbes = @('/', '/zz-breadth-probe', '/zz-breadth-probe/nested?probe=1', '/sample/zz-breadth-probe')
    $list = [System.Collections.Generic.List[object]]::new()
    $index = 0
    foreach ($entry in @($entries)) {
        $label = "Disposition #$index"
        if ($entry -isnot [System.Management.Automation.PSCustomObject]) {
            throw "$label must be an object with $($script:DispositionFields -join ', ')."
        }

        foreach ($property in $entry.PSObject.Properties) {
            if ($script:DispositionFields -cnotcontains $property.Name) {
                throw "$label has unknown field '$($property.Name)'."
            }
        }

        $values = @{}
        foreach ($field in $script:RequiredDispositionFields) {
            $property = $entry.PSObject.Properties[$field]
            $value = $null
            if ($null -ne $property) {
                $value = $property.Value
            }

            if ($value -isnot [string] -or [string]::IsNullOrWhiteSpace($value)) {
                throw "$label field '$field' must be a non-empty JSON string."
            }

            $values[$field] = $value.Trim()
        }

        foreach ($field in $script:OptionalDispositionFields) {
            $property = $entry.PSObject.Properties[$field]
            if ($null -ne $property) {
                if ($property.Value -isnot [string] -or [string]::IsNullOrWhiteSpace([string] $property.Value)) {
                    throw "$label optional field '$field' must be a non-empty JSON string when present."
                }

                $values[$field] = ([string] $property.Value).Trim()
            }
        }

        if ($values.pluginId -notmatch '^[0-9]+$') {
            throw "$label has non-numeric pluginId '$($values.pluginId)'."
        }

        if ($script:Targets -cnotcontains $values.target) {
            throw "$label target must be one of $($script:Targets -join ', '): '$($values.target)'."
        }

        if ($script:DispositionKinds -cnotcontains $values.disposition) {
            throw "$label disposition must be one of $($script:DispositionKinds -join ', '); defects are fixed, not dispositioned: '$($values.disposition)'."
        }

        if ($values.ContainsKey('confidence') -and $script:ConfidenceValues -cnotcontains $values.confidence) {
            throw "$label confidence must be one of $($script:ConfidenceValues -join ', '): '$($values.confidence)'."
        }

        if ($values.ContainsKey('evidenceCondition') -and $values.evidenceCondition -cne 'empty') {
            throw "$label evidenceCondition must be 'empty'; evidence content is never copied into disposition files."
        }

        $reviewBy = [datetime]::MinValue
        if ($values.reviewBy -notmatch '^[0-9]{4}-[0-9]{2}-[0-9]{2}$' -or
            -not [datetime]::TryParseExact(
                $values.reviewBy,
                'yyyy-MM-dd',
                [Globalization.CultureInfo]::InvariantCulture,
                [Globalization.DateTimeStyles]::None,
                [ref] $reviewBy)) {
            throw "$label reviewBy must be a calendar date in the form yyyy-MM-dd: '$($values.reviewBy)'."
        }

        # A far-future date would make a "dated" disposition permanent in practice, so every entry must be re-reviewed
        # within the horizon. Expired entries still load (they suppress nothing and are reported for removal).
        if ($reviewBy.Date -gt $Today.Date.AddDays($script:MaxReviewDays)) {
            throw "$label reviewBy must be no more than $($script:MaxReviewDays) days ahead ($($Today.Date.AddDays($script:MaxReviewDays).ToString('yyyy-MM-dd', [Globalization.CultureInfo]::InvariantCulture))): '$($values.reviewBy)'."
        }

        # Narrow by construction: anchored, rooted at '/', naming one literal path. Only a query part after an escaped
        # '\?' may use regular-expression syntax, and alternation is never allowed.
        $pattern = $values.pathPattern
        if (-not $pattern.StartsWith('^/') -or -not $pattern.EndsWith('$') -or $pattern.EndsWith('\$')) {
            throw "$label pathPattern must be anchored with ^/ and `$: '$pattern'."
        }

        $body = $pattern.Substring(1, $pattern.Length - 2)
        $queryStart = $body.IndexOf('\?', [StringComparison]::Ordinal)
        $pathPart = if ($queryStart -ge 0) { $body.Substring(0, $queryStart) } else { $body }
        if ($pathPart -notmatch '^/(?:[A-Za-z0-9_~%/-]|\\[.\-])+$') {
            throw "$label pathPattern must name one literal, non-root URL path before an optional '\?' query part: '$pattern'."
        }

        if ($pattern -match '(?<!\\)(?:\\\\)*\|') {
            throw "$label pathPattern must not use alternation (|): '$pattern'."
        }

        try {
            $regex = [regex]::new($pattern, [Text.RegularExpressions.RegexOptions]::CultureInvariant, [TimeSpan]::FromSeconds(1))
        }
        catch {
            throw "$label pathPattern is not a valid regular expression: $($_.Exception.Message)"
        }

        foreach ($probe in $breadthProbes) {
            if ($regex.IsMatch($probe)) {
                throw "$label pathPattern is too broad: it matches '$probe': '$pattern'."
            }
        }

        if ($regex.IsMatch($Canary)) {
            throw "$label pathPattern matches the passive-scan canary '$Canary'; the canary can never be suppressed."
        }

        $list.Add([pscustomobject]@{
                Index       = $index
                PluginId    = $values.pluginId
                Target      = $values.target
                PathPattern = $pattern
                Regex       = $regex
                Disposition = $values.disposition
                Rationale   = $values.rationale
                Owner       = $values.owner
                ReviewBy    = $reviewBy.Date
                ReviewCondition = $values.reviewCondition
                Confidence  = if ($values.ContainsKey('confidence')) { $values.confidence } else { $null }
                EvidenceCondition = if ($values.ContainsKey('evidenceCondition')) { $values.evidenceCondition } else { $null }
            })
        $index++
    }

    return , $list.ToArray()
}

function Get-DastGateResult {
    param(
        [Parameter(Mandatory)][string] $ReportJson,
        [AllowEmptyCollection()][string[]] $UrlList = @(),
        [Parameter(Mandatory)][string] $Origin,
        [Parameter(Mandatory)][string] $TargetName,
        [AllowEmptyCollection()][object[]] $DispositionList = @(),
        [Parameter(Mandatory)][string] $Canary,
        [string] $CanaryRule = '10024',
        [string] $Threshold = 'Medium',
        [datetime] $Today = [datetime]::UtcNow.Date
    )

    Assert-LoopbackOrigin -Origin $Origin

    $forTarget = @($DispositionList | Where-Object { $_.Target -ceq $TargetName })
    $expired = @($forTarget | Where-Object { $_.ReviewBy -lt $Today.Date })
    $inForce = @($forTarget | Where-Object { $_.ReviewBy -ge $Today.Date })
    $matchCounts = @{}
    foreach ($disposition in $inForce) {
        $matchCounts[$disposition.Index] = 0
    }

    Assert-UniqueJsonProperty -Json $ReportJson -Label 'ZAP report'

    try {
        $report = $ReportJson | ConvertFrom-Json -Depth 64
    }
    catch {
        throw "ZAP report is not valid JSON: $($_.Exception.Message)"
    }

    if ($null -eq $report -or $null -eq $report.PSObject.Properties['site']) {
        throw 'ZAP report does not contain a site list.'
    }

    $scopeViolations = [System.Collections.Generic.SortedSet[string]]::new([StringComparer]::Ordinal)
    $alerts = [System.Collections.Generic.List[object]]::new()
    $violations = [System.Collections.Generic.List[object]]::new()
    $canaryDetected = $false
    $thresholdCode = $script:RiskCodes[$Threshold]
    $siteCount = 0

    foreach ($site in @($report.site)) {
        if ($null -eq $site) {
            continue
        }

        $siteCount++
        $siteName = [string] $site.'@name'
        if (-not [string]::Equals($siteName, $Origin, [StringComparison]::OrdinalIgnoreCase)) {
            [void] $scopeViolations.Add("report site: $(Get-SafeUrlDisplay -Url $siteName)")
        }

        $siteAlerts = if ($null -ne $site.PSObject.Properties['alerts']) { @($site.alerts) } else { @() }
        foreach ($alert in $siteAlerts) {
            if ($null -eq $alert) {
                continue
            }

            $riskCode = [string] $alert.riskcode
            $riskName = $script:RiskNames[$riskCode]
            if ($null -eq $riskName) {
                throw "ZAP alert '$($alert.alert)' has unknown riskcode '$riskCode'."
            }

            $pluginId = [string] $alert.pluginid
            $instances = if ($null -ne $alert.PSObject.Properties['instances']) { @($alert.instances | Where-Object { $null -ne $_ }) } else { @() }
            $suppressed = 0
            $scannerChecks = 0
            foreach ($instance in $instances) {
                $relative = Get-OriginRelativePath -Url ([string] $instance.uri) -Origin $Origin
                if ($null -eq $relative) {
                    [void] $scopeViolations.Add("alert instance: $(Get-SafeUrlDisplay -Url ([string] $instance.uri))")
                    continue
                }

                if ($relative -ceq $Canary) {
                    if ($pluginId -eq $CanaryRule) {
                        $canaryDetected = $true
                        $scannerChecks++
                    }

                    # Defense in depth: the loader already rejects patterns that match the canary.
                    continue
                }

                foreach ($disposition in $inForce) {
                    if ($disposition.PluginId -ne $pluginId -or -not $disposition.Regex.IsMatch($relative)) {
                        continue
                    }

                    if ($null -ne $disposition.Confidence) {
                        $confidenceProperty = $alert.PSObject.Properties['confidence']
                        $confidenceName = if ($null -eq $confidenceProperty) { $null } else { $script:ConfidenceNames[[string] $confidenceProperty.Value] }
                        if ($null -eq $confidenceName -or $confidenceName -cne $disposition.Confidence) {
                            continue
                        }
                    }

                    if ($disposition.EvidenceCondition -ceq 'empty') {
                        $evidenceProperty = $instance.PSObject.Properties['evidence']
                        if ($null -eq $evidenceProperty -or $evidenceProperty.Value -isnot [string] -or
                            -not [string]::IsNullOrEmpty([string] $evidenceProperty.Value)) {
                            continue
                        }
                    }

                    $matchCounts[$disposition.Index]++
                    $suppressed++
                    break
                }
            }

            # An instance that the count reports but the report does not list can never be shown to be suppressed.
            $declared = 0
            if ($null -ne $alert.PSObject.Properties['count'] -and "$($alert.count)" -match '^[0-9]+$') {
                $declared = [int] $alert.count
            }

            $total = [Math]::Max([Math]::Max($declared, $instances.Count), 1)
            $unsuppressed = $total - $suppressed
            $entry = [pscustomobject]@{
                RiskCode     = [int] $riskCode
                Risk         = $riskName
                PluginId     = $pluginId
                Name         = [string] $alert.alert
                Instances    = $total
                Suppressed   = $suppressed
                Unsuppressed = $unsuppressed
                ScannerChecks = $scannerChecks
            }
            $alerts.Add($entry)
            if ([int] $riskCode -ge $thresholdCode -and $unsuppressed -gt 0) {
                $violations.Add($entry)
            }
        }
    }

    if ($siteCount -eq 0) {
        [void] $scopeViolations.Add('report contains no site for the target origin')
    }

    foreach ($line in $UrlList) {
        if ([string]::IsNullOrWhiteSpace($line)) {
            continue
        }

        if ($null -eq (Get-OriginRelativePath -Url $line -Origin $Origin)) {
            [void] $scopeViolations.Add("requested URL: $(Get-SafeUrlDisplay -Url $line)")
        }
    }

    $requestedCount = @($UrlList | Where-Object { -not [string]::IsNullOrWhiteSpace($_) }).Count
    if ($requestedCount -eq 0) {
        [void] $scopeViolations.Add('exported URL list is empty')
    }

    $severity = [ordered]@{}
    foreach ($riskName in $script:RiskNames.Values) {
        $riskAlerts = @($alerts | Where-Object { $_.Risk -ceq $riskName })
        $detectedCount = 0
        $suppressedCount = 0
        $unsuppressedCount = 0
        foreach ($riskAlert in $riskAlerts) {
            $detectedCount += $riskAlert.Instances
            $suppressedCount += $riskAlert.Suppressed
            $unsuppressedCount += $riskAlert.Unsuppressed
        }
        $severity[$riskName] = [pscustomobject]@{
            Detected     = $detectedCount
            Suppressed   = $suppressedCount
            Unsuppressed = $unsuppressedCount
        }
    }

    $applied = @($inForce | Where-Object { $matchCounts[$_.Index] -gt 0 } | ForEach-Object {
            [pscustomobject]@{
                Disposition = $_
                Matched     = $matchCounts[$_.Index]
            }
        })
    $unsuppressedAtThreshold = 0
    foreach ($violation in $violations) {
        $unsuppressedAtThreshold += $violation.Unsuppressed
    }

    return [pscustomobject]@{
        Target          = $TargetName
        Origin          = $Origin
        Threshold       = $Threshold
        Alerts          = @($alerts | Sort-Object -Property @{ Expression = 'RiskCode'; Descending = $true }, PluginId)
        Severity        = $severity
        Violations      = @($violations)
        UnsuppressedAtThreshold = $unsuppressedAtThreshold
        ScopeViolations = @($scopeViolations)
        CanaryDetected  = $canaryDetected
        RequestedCount  = $requestedCount
        InForce         = $inForce.Count
        Expired         = @($expired)
        Applied         = $applied
        Unused          = @($inForce | Where-Object { $matchCounts[$_.Index] -eq 0 })
        Passed          = ($violations.Count -eq 0 -and $scopeViolations.Count -eq 0 -and $canaryDetected)
    }
}

function Format-DastGateSummary {
    param([Parameter(Mandatory)][object] $Result)

    $lines = [System.Collections.Generic.List[string]]::new()
    $verdict = if ($Result.Passed) { 'passed' } else { 'FAILED' }
    $lines.Add("### ZAP DAST smoke: $($Result.Target)")
    $lines.Add('')
    $lines.Add("Target: **$($Result.Target)** (``$($Result.Origin)``) | Gate: **$verdict** | Threshold: **$($Result.Threshold)** | Unsuppressed instances at or above threshold: **$($Result.UnsuppressedAtThreshold)**")
    $lines.Add('')
    $scopeStatus = if ($Result.ScopeViolations.Count -eq 0) { 'passed' } else { "**FAILED** ($($Result.ScopeViolations.Count) violation(s))" }
    $canaryStatus = if ($Result.CanaryDetected) { 'detected' } else { '**MISSING**' }
    $lines.Add("- Scope guard: $scopeStatus")
    $lines.Add("- Scanner check: $canaryStatus")
    $lines.Add("- URLs requested: $($Result.RequestedCount) | Dispositions in force: $($Result.InForce)")
    $lines.Add('')
    $lines.Add('| Risk | Detected | Suppressed | Unsuppressed |')
    $lines.Add('| --- | ---: | ---: | ---: |')
    foreach ($risk in $script:RiskNames.Values) {
        $row = $Result.Severity[$risk]
        $lines.Add("| $risk | $($row.Detected) | $($row.Suppressed) | $($row.Unsuppressed) |")
    }

    if ($Result.Applied.Count -gt 0) {
        $lines.Add('')
        $lines.Add('Applied reviewed dispositions:')
        foreach ($applied in $Result.Applied) {
            $disposition = $applied.Disposition
            $scope = ConvertTo-MarkdownText -Text (Get-SafeDispositionScope -Pattern $disposition.PathPattern)
            $rationale = ConvertTo-MarkdownText -Text $disposition.Rationale
            $owner = ConvertTo-MarkdownText -Text $disposition.Owner
            $reviewCondition = ConvertTo-MarkdownText -Text $disposition.ReviewCondition
            $conditions = @()
            if ($null -ne $disposition.Confidence) { $conditions += "confidence must remain $($disposition.Confidence)" }
            if ($disposition.EvidenceCondition -ceq 'empty') { $conditions += 'the scanner evidence field must be present and empty' }
            $conditionText = if ($conditions.Count -eq 0) { '' } else { "; match conditions: $($conditions -join ', ')" }
            $lines.Add("- Rule $($disposition.PluginId), scope ``$scope``: $($applied.Matched) instance(s) suppressed as $($disposition.Disposition). Rationale: $rationale. Owner: $owner. Review by $($disposition.ReviewBy.ToString('yyyy-MM-dd')); review trigger: $reviewCondition$conditionText.")
        }
    }

    if ($Result.Alerts.Count -gt 0) {
        $lines.Add('')
        $lines.Add('| Risk | Rule | Alert | Instances | Suppressed | Unsuppressed |')
        $lines.Add('| --- | ---: | --- | ---: | ---: | ---: |')
        foreach ($alert in $Result.Alerts) {
            $name = ConvertTo-MarkdownText -Text $alert.Name
            if ($alert.ScannerChecks -gt 0) {
                $name += " ($($alert.ScannerChecks) designated scanner-check instance(s))"
            }
            $lines.Add("| $($alert.Risk) | $($alert.PluginId) | $name | $($alert.Instances) | $($alert.Suppressed) | $($alert.Unsuppressed) |")
        }
    }

    foreach ($violation in $Result.ScopeViolations) {
        $lines.Add('')
        $lines.Add("- Scope violation: $(ConvertTo-MarkdownText -Text $violation)")
    }

    foreach ($disposition in $Result.Expired) {
        $lines.Add('')
        $safeScope = ConvertTo-MarkdownText -Text (Get-SafeDispositionScope -Pattern $disposition.PathPattern)
        $lines.Add("- Expired disposition #$($disposition.Index) (rule $($disposition.PluginId), ``$safeScope``, review by $($disposition.ReviewBy.ToString('yyyy-MM-dd'))) no longer suppresses anything.")
    }

    foreach ($disposition in $Result.Unused) {
        $lines.Add('')
        $safeScope = ConvertTo-MarkdownText -Text (Get-SafeDispositionScope -Pattern $disposition.PathPattern)
        $lines.Add("- Disposition #$($disposition.Index) (rule $($disposition.PluginId), ``$safeScope``) matched nothing; review whether it can be removed.")
    }

    return ($lines -join [Environment]::NewLine)
}

if ($SelfTest) {
    $origin = 'http://127.0.0.1:41234'
    $canary = '/sample/decision?password=zap-passive-canary'
    $selfTestToday = [datetime] '2026-11-28'
    $urls = @("$origin/", "$origin/sample/decision", "$origin$canary")

    function New-Report {
        param([object[]] $Alerts, [string] $Site = $origin)
        $canaryAlert = @{ pluginid = '10024'; alert = 'Canary'; riskcode = '0'; count = '1'; instances = @(@{ uri = "$origin$canary" }) }
        return (@{ '@version' = 'self-test'; site = @(@{ '@name' = $Site; alerts = @(@($canaryAlert) + @($Alerts)) }) } | ConvertTo-Json -Depth 10)
    }

    function New-Alert {
        param([string] $Plugin, [string] $Risk, [string[]] $Paths)
        return @{ pluginid = $Plugin; alert = "Rule $Plugin"; riskcode = $Risk; count = "$($Paths.Count)"; instances = @($Paths | ForEach-Object { @{ uri = "$origin$_" } }) }
    }

    function New-Disposition {
        param(
            [string] $Plugin = '10038',
            [string] $Pattern = '^/sample/decision$',
            [string] $ReviewBy = '2027-01-01',
            [string] $Disposition = 'acceptable-behavior',
            [string] $TargetName = 'plain-sample',
            [string] $Confidence,
            [string] $EvidenceCondition
        )
        $entry = [ordered]@{ pluginId = $Plugin; target = $TargetName; pathPattern = $Pattern; disposition = $Disposition; rationale = 'self-test'; owner = '@self-test'; reviewBy = $ReviewBy; reviewCondition = 'self-test' }
        if (-not [string]::IsNullOrWhiteSpace($Confidence)) { $entry.confidence = $Confidence }
        if (-not [string]::IsNullOrWhiteSpace($EvidenceCondition)) { $entry.evidenceCondition = $EvidenceCondition }
        return $entry
    }

    function ConvertTo-DispositionJson {
        param([object[]] $Entries)
        return (@{ dispositions = @($Entries) } | ConvertTo-Json -Depth 5)
    }

    function Invoke-Gate {
        param([string] $Report, [object[]] $Dispositions = @(), [string[]] $UrlList = $urls, [string] $Threshold = 'Medium')
        return Get-DastGateResult -ReportJson $Report -UrlList $UrlList -Origin $origin -TargetName 'plain-sample' `
            -DispositionList $Dispositions -Canary $canary -Threshold $Threshold -Today $selfTestToday
    }

    function Assert-SelfTest {
        param([bool] $Condition, [string] $Message)
        if (-not $Condition) {
            throw "DAST alert gate self-test failed: $Message"
        }
    }

    function Assert-Rejected {
        param([scriptblock] $Action, [string] $Expected, [string] $Message)
        try {
            & $Action | Out-Null
        }
        catch {
            if ($_.Exception.Message -match $Expected) {
                return
            }

            throw "DAST alert gate self-test failed: $Message (unexpected error: $($_.Exception.Message))"
        }

        throw "DAST alert gate self-test failed: $Message"
    }

    $clean = Invoke-Gate -Report (New-Report -Alerts @(New-Alert -Plugin '10021' -Risk '1' -Paths @('/sample/decision')))
    Assert-SelfTest $clean.Passed 'a clean report with only a Low alert must pass at the Medium threshold.'

    $medium = Invoke-Gate -Report (New-Report -Alerts @(New-Alert -Plugin '10038' -Risk '2' -Paths @('/')))
    Assert-SelfTest (-not $medium.Passed -and $medium.Violations.Count -eq 1) 'an unsuppressed Medium alert must fail.'

    $high = Invoke-Gate -Report (New-Report -Alerts @(New-Alert -Plugin '40012' -Risk '3' -Paths @('/sample/decision')))
    Assert-SelfTest (-not $high.Passed) 'an unsuppressed High alert must fail.'

    $low = Invoke-Gate -Report (New-Report -Alerts @(New-Alert -Plugin '10021' -Risk '1' -Paths @('/'))) -Threshold 'Low'
    Assert-SelfTest (-not $low.Passed) 'a Low alert must fail when the threshold is Low.'

    $dispositions = ConvertTo-DispositionList -Json (ConvertTo-DispositionJson @(New-Disposition)) -Canary $canary -Today $selfTestToday
    $suppressed = Invoke-Gate -Report (New-Report -Alerts @(New-Alert -Plugin '10038' -Risk '2' -Paths @('/sample/decision'))) -Dispositions $dispositions
    Assert-SelfTest $suppressed.Passed 'a Medium alert covered by an in-force disposition must pass.'

    $partial = Invoke-Gate -Report (New-Report -Alerts @(New-Alert -Plugin '10038' -Risk '2' -Paths @('/sample/decision', '/sample/decision/other'))) -Dispositions $dispositions
    Assert-SelfTest (-not $partial.Passed) 'an instance outside the disposition path must stay unsuppressed.'
    Assert-SelfTest ($partial.Severity['Medium'].Detected -eq 2 -and $partial.Severity['Medium'].Suppressed -eq 1 -and $partial.Severity['Medium'].Unsuppressed -eq 1) 'a partial match must count every instance exactly once in the severity rollup.'

    $otherRule = Invoke-Gate -Report (New-Report -Alerts @(New-Alert -Plugin '10020' -Risk '2' -Paths @('/sample/decision'))) -Dispositions $dispositions
    Assert-SelfTest (-not $otherRule.Passed) 'a disposition must not cover a different rule.'

    $otherTarget = ConvertTo-DispositionList -Json (ConvertTo-DispositionJson @(New-Disposition -TargetName 'packaged-template')) -Canary $canary -Today $selfTestToday
    $wrongTarget = Invoke-Gate -Report (New-Report -Alerts @(New-Alert -Plugin '10038' -Risk '2' -Paths @('/sample/decision'))) -Dispositions $otherTarget
    Assert-SelfTest (-not $wrongTarget.Passed) 'a disposition must not cover a different target.'

    $horizonList = ConvertTo-DispositionList -Json (ConvertTo-DispositionJson @(New-Disposition -ReviewBy '2027-05-27')) -Canary $canary -Today $selfTestToday
    Assert-SelfTest ($horizonList.Count -eq 1) 'a disposition due exactly at the review horizon must load.'
    Assert-Rejected { ConvertTo-DispositionList -Json (ConvertTo-DispositionJson @(New-Disposition -ReviewBy '2027-05-28')) -Canary $canary -Today $selfTestToday } 'no more than 180 days' 'a disposition dated past the review horizon must be rejected.'
    Assert-Rejected { ConvertTo-DispositionList -Json (ConvertTo-DispositionJson @(New-Disposition -ReviewBy '2099-01-01')) -Canary $canary -Today $selfTestToday } 'no more than 180 days' 'an effectively permanent disposition must be rejected.'

    $duplicateDisposition = '{"dispositions":[{"pluginId":"10038","target":"plain-sample","pathPattern":"^/sample/decision$","disposition":"acceptable-behavior","rationale":"r","owner":"@o","reviewBy":"2026-12-01","reviewCondition":"c","reviewBy":"2099-01-01"}]}'
    Assert-Rejected { ConvertTo-DispositionList -Json $duplicateDisposition -Canary $canary -Today $selfTestToday } "repeats property '\$\.dispositions\[0\]\.reviewBy'" 'a duplicated disposition field must be rejected.'
    Assert-Rejected { ConvertTo-DispositionList -Json '{"dispositions":[],"Dispositions":[]}' -Canary $canary -Today $selfTestToday } 'repeats property' 'a case-variant duplicate top-level field must be rejected.'
    $duplicateRisk = (New-Report -Alerts @(New-Alert -Plugin '40012' -Risk '3' -Paths @('/sample/decision'))).Replace('"riskcode": "3"', '"riskcode": "3", "riskcode": "0"')
    Assert-SelfTest ($duplicateRisk.Contains('"riskcode": "0"')) 'the duplicate-riskcode fixture must contain the injected key.'
    Assert-Rejected { Invoke-Gate -Report $duplicateRisk } 'ZAP report repeats property' 'a High alert hidden by a duplicate riskcode must be rejected.'

    $expiredList = ConvertTo-DispositionList -Json (ConvertTo-DispositionJson @(New-Disposition -ReviewBy '2026-11-27')) -Canary $canary -Today $selfTestToday
    $expired = Invoke-Gate -Report (New-Report -Alerts @(New-Alert -Plugin '10038' -Risk '2' -Paths @('/sample/decision'))) -Dispositions $expiredList
    Assert-SelfTest (-not $expired.Passed -and $expired.Expired.Count -eq 1) 'an expired disposition must suppress nothing.'
    Assert-SelfTest ((Format-DastGateSummary -Result $expired).Contains('Expired disposition')) 'the summary must distinguish an expired disposition.'

    $conditionalJson = ConvertTo-DispositionJson @(
        New-Disposition -Plugin '6' -Pattern '^/Account/Login\?returnUrl=.*$' -Confidence 'Low' -EvidenceCondition 'empty'
    )
    $conditional = ConvertTo-DispositionList -Json $conditionalJson -Canary $canary -Today $selfTestToday
    $conditionalAlert = @{
        pluginid = '6'; alert = "Path Traversal | synthetic`nname"; riskcode = '3'; confidence = '1'; count = '1'
        instances = @(@{ uri = "$origin/Account/Login?returnUrl=private-token"; evidence = '' })
    }
    $conditionalResult = Invoke-Gate -Report (New-Report -Alerts @($conditionalAlert)) -Dispositions $conditional
    Assert-SelfTest $conditionalResult.Passed 'a conditional disposition must suppress an exact low-confidence instance with a present, empty evidence field.'
    Assert-SelfTest ($conditionalResult.Severity['High'].Detected -eq 1 -and $conditionalResult.Severity['High'].Suppressed -eq 1 -and $conditionalResult.Severity['High'].Unsuppressed -eq 0) 'the conditional fixture must render the required High severity counts.'
    $conditionalSummary = Format-DastGateSummary -Result $conditionalResult
    Assert-SelfTest ($conditionalSummary.Contains('Applied reviewed dispositions:') -and $conditionalSummary.Contains('1 instance(s) suppressed')) 'the summary must explain each applied disposition and matched instance count.'
    Assert-SelfTest ($conditionalSummary.Contains('Path Traversal \| synthetic name')) 'scanner-provided alert names must be single-line and Markdown-escaped.'
    Assert-SelfTest (-not $conditionalSummary.Contains('private-token') -and -not $conditionalSummary.Contains('returnUrl=.*')) 'the summary must omit raw query values and query match expressions.'

    $changedEvidenceAlert = $conditionalAlert.Clone()
    $changedEvidenceAlert.instances = @(@{ uri = "$origin/Account/Login?returnUrl=private-token"; evidence = 'new scanner evidence' })
    Assert-SelfTest (-not (Invoke-Gate -Report (New-Report -Alerts @($changedEvidenceAlert)) -Dispositions $conditional).Passed) 'new evidence must leave a conditionally dispositioned instance unsuppressed.'

    $strongerConfidenceAlert = $conditionalAlert.Clone()
    $strongerConfidenceAlert.confidence = '2'
    Assert-SelfTest (-not (Invoke-Gate -Report (New-Report -Alerts @($strongerConfidenceAlert)) -Dispositions $conditional).Passed) 'stronger confidence must leave a low-confidence disposition unmatched.'

    $unknownConfidenceAlert = $conditionalAlert.Clone()
    $unknownConfidenceAlert.confidence = '9'
    Assert-SelfTest (-not (Invoke-Gate -Report (New-Report -Alerts @($unknownConfidenceAlert)) -Dispositions $conditional).Passed) 'an unknown scanner confidence code must not verify a disposition condition.'

    $missingConditionAlert = $conditionalAlert.Clone()
    $missingConditionAlert.Remove('confidence')
    $missingConditionAlert.instances = @(@{ uri = "$origin/Account/Login?returnUrl=private-token" })
    Assert-SelfTest (-not (Invoke-Gate -Report (New-Report -Alerts @($missingConditionAlert)) -Dispositions $conditional).Passed) 'missing scanner fields must not verify required disposition conditions.'

    $exampleInfo = New-Alert -Plugin '10049' -Risk '0' -Paths @('/', '/sample/decision', '/sample/ledger/example')
    $example = Invoke-Gate -Report (New-Report -Alerts @($conditionalAlert, $exampleInfo)) -Dispositions $conditional
    Assert-SelfTest ($example.Passed -and $example.Severity['High'].Detected -eq 1 -and $example.Severity['High'].Suppressed -eq 1 -and $example.Severity['Informational'].Detected -eq 4) 'the worked example must contain one suppressed High and four Informational instances, including the scanner check.'
    $secondHigh = @{
        pluginid = '6'; alert = 'Path Traversal'; riskcode = '3'; confidence = '1'; count = '2'
        instances = @(
            @{ uri = "$origin/Account/Login?returnUrl=private-token"; evidence = '' },
            @{ uri = "$origin/sample/decision"; evidence = '' }
        )
    }
    $secondHighResult = Invoke-Gate -Report (New-Report -Alerts @($secondHigh, $exampleInfo)) -Dispositions $conditional
    Assert-SelfTest (-not $secondHighResult.Passed -and $secondHighResult.UnsuppressedAtThreshold -eq 1) 'a second unmatched High instance must fail the gate.'

    $noAlerts = Invoke-Gate -Report (@{ site = @(@{ '@name' = $origin; alerts = @() }) } | ConvertTo-Json -Depth 5)
    $noAlertsSummary = Format-DastGateSummary -Result $noAlerts
    Assert-SelfTest (-not $noAlerts.Passed -and $noAlertsSummary.Contains('| High | 0 | 0 | 0 |') -and $noAlertsSummary.Contains('Scanner check: **MISSING**')) 'a no-alert report must show all-zero severities and fail the missing scanner prerequisite.'

    $redactedScope = Invoke-Gate -Report (New-Report -Alerts @()) -UrlList @($urls + 'https://user:secret@example.invalid/path?token=private-token')
    $redactedScopeSummary = Format-DastGateSummary -Result $redactedScope
    Assert-SelfTest (-not $redactedScopeSummary.Contains('secret') -and -not $redactedScopeSummary.Contains('private-token') -and $redactedScopeSummary.Contains('redacted')) 'scope diagnostics must redact credentials and query values.'

    $uncounted = @{ pluginid = '10038'; alert = 'Uncounted'; riskcode = '2'; count = '3'; instances = @(@{ uri = "$origin/sample/decision" }) }
    $hidden = Invoke-Gate -Report (New-Report -Alerts @($uncounted)) -Dispositions $dispositions
    Assert-SelfTest (-not $hidden.Passed) 'instances the count reports but the report omits must stay unsuppressed.'

    # The canary is excluded only from disposition matching; a Medium alert on the canary URL still counts as unsuppressed.
    $canaryMedium = Invoke-Gate -Report (New-Report -Alerts @(New-Alert -Plugin '10038' -Risk '2' -Paths @($canary))) -Dispositions $dispositions
    Assert-SelfTest (-not $canaryMedium.Passed -and $canaryMedium.Violations.Count -eq 1 -and $canaryMedium.Violations[0].Unsuppressed -eq 1) 'a Medium alert on the canary URL must stay unsuppressed.'

    $noCanaryReport =(@{ site = @(@{ '@name' = $origin; alerts = @() }) } | ConvertTo-Json -Depth 5)
    $noCanary = Invoke-Gate -Report $noCanaryReport
    Assert-SelfTest (-not $noCanary.Passed -and -not $noCanary.CanaryDetected) 'a missing canary must fail.'

    foreach ($foreignSite in @('http://127.0.0.1:41235', 'http://example.invalid', 'http://127.0.0.1:412345')) {
        $foreign = Invoke-Gate -Report (New-Report -Alerts @() -Site $foreignSite)
        Assert-SelfTest (-not $foreign.Passed) "a foreign report site must fail: $foreignSite"
    }

    foreach ($foreignUrl in @('http://127.0.0.1:412340/', 'http://127.0.0.1:41234@evil.invalid/', 'https://example.invalid/', 'http://127.0.0.1:41235/')) {
        $foreign = Invoke-Gate -Report (New-Report -Alerts @()) -UrlList @($urls + $foreignUrl)
        Assert-SelfTest (-not $foreign.Passed) "a foreign requested URL must fail: $foreignUrl"
    }

    $foreignInstance = @{ pluginid = '10021'; alert = 'Foreign'; riskcode = '1'; count = '1'; instances = @(@{ uri = 'http://example.invalid/' }) }
    Assert-SelfTest (-not (Invoke-Gate -Report (New-Report -Alerts @($foreignInstance))).Passed) 'a foreign alert instance must fail.'

    Assert-SelfTest (-not (Invoke-Gate -Report (New-Report -Alerts @()) -UrlList @()).Passed) 'an empty URL export must fail.'

    Assert-Rejected { Get-DastGateResult -ReportJson '{}' -Origin 'http://localhost:8080' -TargetName 'plain-sample' -Canary $canary -Today $selfTestToday } 'loopback origin' 'a non-loopback origin must be rejected.'
    Assert-Rejected { Invoke-Gate -Report 'not json' } 'not valid JSON' 'a malformed report must be rejected.'
    Assert-Rejected { Invoke-Gate -Report '{}' } 'site list' 'a report without sites must be rejected.'

    $badDispositions = @(
        @{ Entry = (New-Disposition -Pattern '^/.*$'); Expected = 'literal' },
        @{ Entry = (New-Disposition -Pattern '/sample/decision$'); Expected = 'anchored' },
        @{ Entry = (New-Disposition -Pattern '^/sample/decision'); Expected = 'anchored' },
        @{ Entry = (New-Disposition -Pattern '^/sample/.+$'); Expected = 'literal' },
        @{ Entry = (New-Disposition -Pattern '^/sample/decision$|^/.*$'); Expected = 'literal|alternation' },
        @{ Entry = (New-Disposition -Pattern '^/sample/decision\?.*$'); Expected = 'canary' },
        @{ Entry = (New-Disposition -Pattern '^/$'); Expected = 'literal' },
        @{ Entry = (New-Disposition -Disposition 'defect'); Expected = 'defects are fixed' },
        @{ Entry = (New-Disposition -TargetName 'production'); Expected = 'target must be one of' },
        @{ Entry = (New-Disposition -Plugin 'abc'); Expected = 'non-numeric' },
        @{ Entry = (New-Disposition -ReviewBy '2026-02-30'); Expected = 'calendar date' }
    )
    foreach ($case in $badDispositions) {
        $json = ConvertTo-DispositionJson @($case.Entry)
        Assert-Rejected { ConvertTo-DispositionList -Json $json -Canary $canary -Today $selfTestToday } $case.Expected "disposition pattern '$($case.Entry.pathPattern)' ($($case.Expected)) must be rejected."
    }

    $extraField = New-Disposition
    $extraField['scope'] = 'everything'
    Assert-Rejected { ConvertTo-DispositionList -Json (ConvertTo-DispositionJson @($extraField)) -Canary $canary -Today $selfTestToday } 'unknown field' 'an unknown disposition field must be rejected.'

    $missingField = New-Disposition
    $missingField.Remove('owner')
    Assert-Rejected { ConvertTo-DispositionList -Json (ConvertTo-DispositionJson @($missingField)) -Canary $canary -Today $selfTestToday } "field 'owner'" 'a missing disposition field must be rejected.'

    Assert-Rejected { ConvertTo-DispositionList -Json (ConvertTo-DispositionJson @(New-Disposition -Confidence 'Unknown')) -Canary $canary -Today $selfTestToday } 'confidence must be one of' 'an unknown confidence condition must be rejected.'
    Assert-Rejected { ConvertTo-DispositionList -Json (ConvertTo-DispositionJson @(New-Disposition -EvidenceCondition 'absent')) -Canary $canary -Today $selfTestToday } "evidenceCondition must be 'empty'" 'an unverifiable evidence condition must be rejected.'

    Assert-Rejected { ConvertTo-DispositionList -Json '{"dispositions":{}}' -Canary $canary -Today $selfTestToday } 'array' 'a non-array dispositions value must be rejected.'
    Assert-Rejected { ConvertTo-DispositionList -Json '{"dispositions":[],"extra":1}' -Canary $canary -Today $selfTestToday } 'unknown top-level' 'an unknown top-level field must be rejected.'

    $processTestRoot = Join-Path ([IO.Path]::GetTempPath()) "asibackbone-dast-gate-$([guid]::NewGuid().ToString('N'))"
    try {
        $null = New-Item -ItemType Directory -Path $processTestRoot
        $reportFile = Join-Path $processTestRoot 'report.json'
        $urlsFile = Join-Path $processTestRoot 'urls.txt'
        $dispositionsFile = Join-Path $processTestRoot 'dispositions.json'
        $summaryFile = Join-Path $processTestRoot 'summary.md'
        Set-Content -LiteralPath $urlsFile -Value $urls
        Set-Content -LiteralPath $dispositionsFile -Value '{"dispositions":[]}'

        Set-Content -LiteralPath $reportFile -Value (New-Report -Alerts @(New-Alert -Plugin '10021' -Risk '1' -Paths @('/')))
        & pwsh -NoLogo -NoProfile -NonInteractive -File $PSCommandPath -ReportPath $reportFile -UrlListPath $urlsFile -TargetUrl $origin -Target 'plain-sample' -DispositionsPath $dispositionsFile -SummaryPath $summaryFile *> $null
        Assert-SelfTest ($LASTEXITCODE -eq 0) 'the process must exit zero for a passing evaluated result.'

        Set-Content -LiteralPath $reportFile -Value (New-Report -Alerts @(New-Alert -Plugin '10038' -Risk '2' -Paths @('/')))
        & pwsh -NoLogo -NoProfile -NonInteractive -File $PSCommandPath -ReportPath $reportFile -UrlListPath $urlsFile -TargetUrl $origin -Target 'plain-sample' -DispositionsPath $dispositionsFile -SummaryPath $summaryFile *> $null
        Assert-SelfTest ($LASTEXITCODE -eq 1) 'the process must exit one for a failing evaluated result.'
    }
    finally {
        if (Test-Path -LiteralPath $processTestRoot) {
            Remove-Item -LiteralPath $processTestRoot -Recurse -Force
        }
    }

    # The failing child above is expected and already asserted. Do not leak its native exit code to a workflow step
    # that invokes this script before running the live scans.
    $global:LASTEXITCODE = 0
    Write-Host 'DAST alert gate self-test passed.'
    return
}

$resolvedDispositions = (Resolve-Path -LiteralPath $DispositionsPath).Path
$dispositionList = ConvertTo-DispositionList -Json (Get-Content -Raw -LiteralPath $resolvedDispositions) -Canary $CanaryPath
if ($ValidateDispositionsOnly) {
    Write-Host "DAST alert dispositions are valid ($($dispositionList.Count) entries)."
    return
}

foreach ($required in @(
        @{ Name = 'ReportPath'; Value = $ReportPath },
        @{ Name = 'UrlListPath'; Value = $UrlListPath },
        @{ Name = 'TargetUrl'; Value = $TargetUrl },
        @{ Name = 'Target'; Value = $Target })) {
    if ([string]::IsNullOrWhiteSpace($required.Value)) {
        throw "-$($required.Name) is required."
    }
}

foreach ($path in @($ReportPath, $UrlListPath)) {
    if (-not (Test-Path -LiteralPath $path -PathType Leaf)) {
        throw "Required ZAP output was not found: $path"
    }
}

$result = Get-DastGateResult `
    -ReportJson (Get-Content -Raw -LiteralPath $ReportPath) `
    -UrlList @(Get-Content -LiteralPath $UrlListPath) `
    -Origin $TargetUrl `
    -TargetName $Target `
    -DispositionList $dispositionList `
    -Canary $CanaryPath `
    -CanaryRule $CanaryPluginId `
    -Threshold $FailOnRisk

$summary = Format-DastGateSummary -Result $result
if ([string]::IsNullOrWhiteSpace($SummaryPath)) {
    Write-Host $summary
}
else {
    Add-Content -LiteralPath $SummaryPath -Value ($summary + [Environment]::NewLine)
    Write-Host $summary
}

if (-not $result.Passed) {
    foreach ($violation in $result.Violations) {
        Write-Error "Unsuppressed $($violation.Risk) alert $($violation.PluginId) ($($violation.Name)): $($violation.Unsuppressed) instance(s)." -ErrorAction Continue
    }

    foreach ($violation in $result.ScopeViolations) {
        Write-Error "Scope violation: $violation" -ErrorAction Continue
    }

    if (-not $result.CanaryDetected) {
        Write-Error "Passive-scan canary rule $CanaryPluginId was not raised on $CanaryPath." -ErrorAction Continue
    }

    exit 1
}
