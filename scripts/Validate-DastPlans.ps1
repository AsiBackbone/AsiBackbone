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

# Exclusions that apply only to the '<context>-active' context, for routes that are safe to request during discovery but
# write state on every request, so they must never be attacked. ZAP treats a path excluded by any context as out of
# scope for the whole session, so a plan with an active-only context must set scanOnlyInScope to false or that route
# loses its passive analysis and the canary (PR #988, run 46223212222).
$script:RequiredActiveExclusions = @{
    'plain-sample.yaml'      = @(
        '^${TARGET_URL_REGEX}/sample/decision(?:[/?#].*)?$'
    )
    'packaged-template.yaml' = @()
}

# Canonical job order. Reports and the URL export come last so they capture the active phase.
$script:JobOrder = @('passiveScan-config', 'requestor', 'spider', 'passiveScan-wait', 'activeScan', 'export', 'report', 'report')

function Get-BoundedValue {
    param(
        [Parameter(Mandatory)][string] $Body,
        [Parameter(Mandatory)][string] $Key
    )

    # ZAP's YAML loader lets a later duplicate key override an earlier one, so a repeated key is never a valid bound.
    if ([regex]::Matches($Body, "(?m)^[ \t]+$([regex]::Escape($Key))[ \t]*:").Count -gt 1) {
        return -1
    }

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

        [string[]] $RequiredExclusions = @(),

        [string[]] $RequiredActiveExclusions = @(),

        # Reviewed rules that must all be listed and enabled. The live plans require the whole allowlist, so dropping or
        # disabling a rule cannot quietly shrink the active scan while the passive canary keeps the gate green.
        [string[]] $RequiredActiveRules = @()
    )

    $errors = [System.Collections.Generic.List[string]]::new()

    if ($Text -notmatch '\$\{TARGET_URL\}') {
        $errors.Add("$Name must use the TARGET_URL environment variable.")
    }

    if ($Text -match 'https?://') {
        $errors.Add("$Name contains a literal URL; targets must use TARGET_URL.")
    }

    # Only the variables run-zap-plan.sh supplies may appear, so no other environment value can name a target.
    foreach ($variable in @([regex]::Matches($Text, '\$\{(?<name>[^}]*)\}') | ForEach-Object { $_.Groups['name'].Value } | Sort-Object -Unique)) {
        if (@('TARGET_URL', 'TARGET_URL_REGEX', 'REPORT_SLUG') -cnotcontains $variable) {
            $errors.Add("$Name references unsupported variable `${$variable}; only TARGET_URL, TARGET_URL_REGEX, and REPORT_SLUG are allowed.")
        }
    }

    # Every request seed (context urls, spider url, requestor urls) must be on the target origin.
    $contextSeeds = @([regex]::Matches($Text, '(?m)^[ ]{6}urls:[ ]*\r?\n(?<items>(?:[ ]{8}-[^\r\n]*\r?\n)+)') | ForEach-Object {
        [regex]::Matches($_.Groups['items'].Value, '(?m)^[ ]{8}-[ ]+(?<url>[^\r\n]*?)[ ]*\r?$') | ForEach-Object { $_.Groups['url'].Value.Trim('"', "'") }
    })
    $urlKeys = @([regex]::Matches($Text, '(?m)^[^#\r\n]*\burls?[ \t]*:[ \t]*(?<value>[^\r\n]*?)[ \t]*\r?$') | ForEach-Object { $_.Groups['value'].Value.Trim('"', "'") })
    foreach ($seed in @($contextSeeds) + @($urlKeys | Where-Object { $_ -ne '' })) {
        if (-not $seed.StartsWith('${TARGET_URL}/', [StringComparison]::Ordinal)) {
            $errors.Add("$Name request seed '$seed' must start with `${TARGET_URL}/.")
        }
    }

    # Contexts and the spider start only at the origin root; deeper starting points are reserved for the requestor, whose
    # seeds are checked against the reviewed exclusions below.
    foreach ($seed in $contextSeeds) {
        if ($seed -cne '${TARGET_URL}/') {
            $errors.Add("$Name context URL '$seed' must be exactly `${TARGET_URL}/.")
        }
    }

    $jobPattern = '(?ms)^[ ]{2}-[ ]+type:[ ]*(?<type>[A-Za-z][A-Za-z0-9-]*)[ ]*(?:#[^\r\n]*)?\r?\n(?<body>.*?)(?=^[ ]{2}-[ ]+type:|\z)'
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

    # ZAP's YAML loader lets a later duplicate key override an earlier one, so a checked setting must appear only once.
    foreach ($topKey in @('^env:', '^jobs:', '^  contexts:')) {
        if ([regex]::Matches($Text, "(?m)$topKey").Count -ne 1) {
            $errors.Add("$Name must define $($topKey.TrimStart('^').Trim()) exactly once.")
        }
    }

    if ([regex]::Matches($Text, '(?m)^  parameters:').Count -gt 1) {
        $errors.Add("$Name must define env parameters at most once.")
    }

    # The plan's skeleton is fixed: top level holds only env then jobs, and env holds only contexts and parameters. ZAP's
    # env also accepts mappings such as 'proxy' (which would route every scan request through another host) and 'vars'
    # that no other check inspects.
    $topLevelLines = @($Text -split '\r?\n' | Where-Object { $_ -match '^[^ #\r\n]' })
    if ((@($topLevelLines | ForEach-Object { $_.TrimEnd() }) -join '|') -cne 'env:|jobs:') {
        $errors.Add("$Name top level must contain exactly 'env:' followed by 'jobs:' in block style.")
    }

    $envSection = [regex]::Match($Text, '(?ms)^env:[ ]*\r?\n(?<body>.*?)(?=^jobs:|\z)')
    if ($envSection.Success) {
        $envLines = @($envSection.Groups['body'].Value -split '\r?\n' | Where-Object { $_ -match '^ {0,3}[^ #\r\n]' })
        if ((@($envLines | ForEach-Object { $_.TrimEnd() }) -join '|') -cne '  contexts:|  parameters:') {
            $errors.Add("$Name env must contain exactly 'contexts:' followed by 'parameters:' in block style; found: $(@($envLines | ForEach-Object { $_.Trim() }) -join ', ').")
        }
    }

    # Plan execution controls. failOnError and continueOnFailure make any job error (for example an active scan that
    # cannot start) stop the plan with a failing exit code instead of leaving a report that the canary alone would pass.
    # failOnWarning stays false because the packaged template's spider always warns on its expected 403, and
    # run-zap-plan.sh accepts only exit 0 or the completed-with-warnings exit 2.
    $envParameters = [regex]::Match($Text, '(?m)^  parameters:[ ]*\r?\n(?<items>(?:(?:[ ]{4}[^\r\n]*|[ ]*#[^\r\n]*|[ ]*)\r?\n)*)')
    $envSettings = @()
    if ($envParameters.Success) {
        $envSettings = @($envParameters.Groups['items'].Value -split '\r?\n' |
            Where-Object { $_ -notmatch '^[ ]*(?:#.*)?$' } |
            ForEach-Object { $_.Trim() -replace '[ \t]+#.*$', '' })
    }

    $expectedEnvSettings = @('failOnError: true', 'failOnWarning: false', 'continueOnFailure: false', 'progressToStdout: true')
    if ((@($envSettings | Sort-Object) -join '|') -cne (@($expectedEnvSettings | Sort-Object) -join '|')) {
        $errors.Add("$Name env parameters must be exactly $($expectedEnvSettings -join ', ') so a failing job fails the plan.")
    }

    $singletonKeys = @(
        'parameters', 'policyDefinition', 'requests', 'context', 'scanOnlyInScope', 'maxAlertsPerRule', 'maxDuration', 'maxDepth',
        'maxChildren', 'threadCount', 'postForm', 'acceptCookies', 'maxScanDurationInMins', 'maxRuleDurationInMins',
        'threadPerHost', 'delayInMs', 'addQueryParam', 'handleAntiCSRFTokens', 'scanHeadersAllRequests',
        'injectPluginIdInHeader', 'defaultStrength', 'defaultThreshold', 'rules', 'source', 'fileName', 'template',
        'reportDir', 'reportFile'
    )
    foreach ($job in $jobs) {
        foreach ($key in $singletonKeys) {
            if ([regex]::Matches($job.Body, "(?m)^[ \t]+[`"']?$key[`"']?[ \t]*:").Count -gt 1) {
                $errors.Add("$Name $($job.Type) job repeats '$key'; duplicate YAML keys can override checked values.")
            }
        }
    }

    # Every job setting must sit at its reviewed place in canonical block-style YAML. A value check that searched the whole
    # job would otherwise accept a required setting moved somewhere ZAP ignores (for example maxScanDurationInMins under a
    # rule, leaving the scan unbounded), and an unlisted ZAP option (for example an activeScan 'url', 'user', or 'policy')
    # could retarget the scan or replace the allowlist without tripping any value check below.
    $jobSlots = @{
        'passiveScan-config' = @('parameters', 'parameters.scanOnlyInScope', 'parameters.maxAlertsPerRule')
        'requestor'          = @('requests', 'requests[].url', 'requests[].method')
        'spider'             = @('parameters') + @('context', 'url', 'maxDuration', 'maxDepth', 'maxChildren', 'threadCount', 'acceptCookies', 'postForm' | ForEach-Object { "parameters.$_" })
        'passiveScan-wait'   = @('parameters', 'parameters.maxDuration')
        'activeScan'         = @('parameters') + @(
            'context', 'maxScanDurationInMins', 'maxRuleDurationInMins', 'threadPerHost', 'addQueryParam', 'handleAntiCSRFTokens',
            'scanHeadersAllRequests', 'injectPluginIdInHeader', 'maxAlertsPerRule' | ForEach-Object { "parameters.$_" }) + @(
            'policyDefinition', 'policyDefinition.defaultStrength', 'policyDefinition.defaultThreshold', 'policyDefinition.rules',
            'policyDefinition.rules[].id', 'policyDefinition.rules[].name', 'policyDefinition.rules[].threshold')
        'export'             = @('parameters') + @('type', 'source', 'fileName' | ForEach-Object { "parameters.$_" })
        'report'             = @('parameters') + @('template', 'reportDir', 'reportFile', 'reportTitle', 'reportDescription', 'displayReport' | ForEach-Object { "parameters.$_" })
    }
    foreach ($job in $jobs) {
        if (-not $jobSlots.ContainsKey($job.Type)) {
            continue
        }

        $stack = [System.Collections.Generic.List[object]]::new()
        foreach ($line in ($job.Body -split '\r?\n')) {
            if ($line -match '^[ ]*(?:#.*)?$') {
                continue
            }

            $lineMatch = [regex]::Match($line, '^(?<indent>[ ]*)(?<dash>-[ ]+)?(?<key>[A-Za-z][A-Za-z0-9]*):(?:[ ]|$)')
            if (-not $lineMatch.Success) {
                $errors.Add("$Name $($job.Type) job has a non-canonical line: $($line.Trim())")
                continue
            }

            $hasDash = $lineMatch.Groups['dash'].Success
            $keyIndent = $lineMatch.Groups['indent'].Length + $lineMatch.Groups['dash'].Length
            while ($stack.Count -gt 0 -and $stack[$stack.Count - 1].Indent -ge $keyIndent) {
                $stack.RemoveAt($stack.Count - 1)
            }

            $parent = if ($stack.Count -gt 0) { $stack[$stack.Count - 1] } else { $null }
            if ($hasDash -and $null -ne $parent) {
                $parent.IsList = $true
            }

            $expectedIndent = if ($null -eq $parent) { 4 } elseif ($parent.IsList) { $parent.Indent + 4 } else { $parent.Indent + 2 }
            $segments = @($stack | ForEach-Object { if ($_.IsList) { "$($_.Name)[]" } else { $_.Name } })
            $key = $lineMatch.Groups['key'].Value
            $path = (@($segments) + $key) -join '.'
            if ($keyIndent -ne $expectedIndent -or ($hasDash -and $null -eq $parent) -or $jobSlots[$job.Type] -cnotcontains $path) {
                $errors.Add("$Name $($job.Type) job has setting '$key' outside its reviewed place ($path).")
            }

            $stack.Add([pscustomobject]@{ Indent = $keyIndent; Name = $key; IsList = $false })
        }
    }

    $actualOrder = @($jobs | ForEach-Object Type)
    if (($actualOrder -join ',') -cne ($script:JobOrder -join ',')) {
        $errors.Add("$Name jobs must be exactly, in order: $($script:JobOrder -join ', '); found: $($actualOrder -join ', ').")
    }

    # Contexts: the discovery context, plus an optional '<name>-active' context that the active scan uses to exclude
    # routes that write durable state on every request. Each context is anchored to the escaped origin and keeps every
    # reviewed exclusion.
    $contextBlocks = @([regex]::Matches(
            $Text,
            '(?ms)^[ ]{4}-[ ]+name:[ ]*(?<name>[a-z0-9-]+)[ ]*\r?\n(?<body>.*?)(?=^[ ]{4}-[ ]+name:|^[ ]{2}[A-Za-z]|^[A-Za-z]|\z)') |
        ForEach-Object { [pscustomobject]@{ Name = $_.Groups['name'].Value; Body = $_.Groups['body'].Value } })
    $contextName = $null
    $activeContextName = $null
    if ($contextBlocks.Count -lt 1 -or $contextBlocks.Count -gt 2 -or
        [regex]::Matches($Text, '(?m)^[ \t]*-?[ \t]*name:[ \t]*[a-z0-9-]+[ \t]*$').Count -ne $contextBlocks.Count) {
        $errors.Add("$Name must define one discovery context and at most one '-active' context.")
    }
    else {
        $contextName = $contextBlocks[0].Name
        if ($contextBlocks.Count -eq 2) {
            if ($contextBlocks[1].Name -cne "$contextName-active") {
                $errors.Add("$Name second context must be named '$contextName-active'.")
            }
            else {
                $activeContextName = $contextBlocks[1].Name
            }
        }
    }

    if ($RequiredActiveExclusions.Count -gt 0 -and $null -eq $activeContextName) {
        $errors.Add("$Name must define a '-active' context for its active-scan-only exclusions.")
    }

    $anchoredInclude = '"^${TARGET_URL_REGEX}(?:[/?#].*)?$"'
    foreach ($context in $contextBlocks) {
        $includeSection = [regex]::Match($context.Body, '(?m)^[ ]{6}includePaths:[ ]*\r?\n(?<items>(?:[ ]{8}[^\r\n]*(?:\r?\n|\z))+)')
        $includeItems = @()
        if ($includeSection.Success) {
            $includeItems = @([regex]::Matches($includeSection.Groups['items'].Value, '(?m)^[ ]{8}-[ ]+(?<item>[^\r\n]*?)[ ]*\r?$') |
                ForEach-Object { $_.Groups['item'].Value })
        }

        if ($includeItems.Count -ne 1 -or $includeItems[0] -cne $anchoredInclude) {
            $errors.Add("$Name context $($context.Name) must define exactly one includePaths entry anchoring it to the regex-escaped TARGET_URL_REGEX origin.")
        }

        $required = @($RequiredExclusions)
        if ($null -ne $activeContextName -and $context.Name -ceq $activeContextName) {
            $required += @($RequiredActiveExclusions)
        }

        foreach ($exclusion in $required) {
            $line = '(?m)^[ ]{8}-[ ]+"' + [regex]::Escape($exclusion) + '"[ ]*\r?$'
            if ($context.Body -notmatch $line) {
                $errors.Add("$Name context $($context.Name) must keep the reviewed exclusion $exclusion.")
            }
        }

        # Extra exclusions are rejected too: an unreviewed broad pattern could silently empty the active scan while the
        # canary-based gate still passes.
        $excludeSection = [regex]::Match($context.Body, '(?m)^[ ]{6}excludePaths:[ ]*\r?\n(?<items>(?:(?:[ ]{8}[^\r\n]*|[ ]*#[^\r\n]*)(?:\r?\n|\z))+)')
        $excludeItems = @()
        if ($excludeSection.Success) {
            $excludeItems = @([regex]::Matches($excludeSection.Groups['items'].Value, '(?m)^[ ]{8}-[ ]+"(?<item>[^"\r\n]*)"[ ]*\r?$') |
                ForEach-Object { $_.Groups['item'].Value })
        }

        $excludeEntryCount = if ($excludeSection.Success) { [regex]::Matches($excludeSection.Groups['items'].Value, '(?m)^[ ]{8}-').Count } else { 0 }
        foreach ($extra in @($excludeItems | Where-Object { $required -cnotcontains $_ })) {
            $errors.Add("$Name context $($context.Name) has unreviewed exclusion $extra.")
        }

        if ($excludeEntryCount -ne $excludeItems.Count -or $excludeItems.Count -ne @($excludeItems | Sort-Object -Unique).Count) {
            $errors.Add("$Name context $($context.Name) excludePaths must be unique, double-quoted, reviewed patterns.")
        }

        if ($context.Body -match '(?m)^[ ]{6}excludePaths:' -and [regex]::Matches($context.Body, '(?m)^[ ]{6}excludePaths:').Count -ne 1) {
            $errors.Add("$Name context $($context.Name) must define excludePaths once.")
        }

        # A later duplicate key would override the validated scope, so every context key appears exactly once and only
        # the reviewed keys are allowed.
        $contextKeys = @([regex]::Matches($context.Body, '(?m)^[ \t]+["'']?(?<key>[A-Za-z][A-Za-z0-9]*)["'']?[ \t]*:') |
            Where-Object { $_.Value -notmatch '^[ ]{8}' } | ForEach-Object { $_.Groups['key'].Value })
        foreach ($key in @($contextKeys | Group-Object | Where-Object Count -GT 1 | ForEach-Object Name)) {
            $errors.Add("$Name context $($context.Name) repeats '$key'; duplicate YAML keys can override the validated scope.")
        }

        foreach ($key in @($contextKeys | Where-Object { @('urls', 'includePaths', 'excludePaths') -cnotcontains $_ })) {
            $errors.Add("$Name context $($context.Name) has unreviewed key '$key'.")
        }

        foreach ($key in @('urls', 'includePaths')) {
            if ($contextKeys -cnotcontains $key) {
                $errors.Add("$Name context $($context.Name) must define $key.")
            }
        }
    }

    # TARGET_URL is a literal origin whose dots would be regex wildcards, so path patterns must use TARGET_URL_REGEX.
    if ($Text -match '(?m)^[ ]{8}-[ ]+"\^\$\{TARGET_URL\}') {
        $errors.Add("$Name include and exclude patterns must use the regex-escaped TARGET_URL_REGEX, not TARGET_URL.")
    }

    # Passive scanning stays in scope unless an active-only context exists. That context's exclusions make their routes
    # out of scope for the whole session, so only then must passive scanning include out-of-scope messages to keep
    # those routes' passive analysis and the canary. The alert gate still fails on any non-loopback URL.
    $passiveConfig = @($jobs | Where-Object Type -EQ 'passiveScan-config')
    $expectedScanOnlyInScope = if ($null -ne $activeContextName) { 'false' } else { 'true' }
    if ($passiveConfig.Count -eq 1 -and
        $passiveConfig[0].Body -notmatch "(?m)^[ \t]+scanOnlyInScope:[ \t]*$expectedScanOnlyInScope[ \t]*(?:#.*)?$") {
        $errors.Add("$Name passiveScan-config must set scanOnlyInScope to $expectedScanOnlyInScope.")
    }

    # A per-rule cap would drop instances from the report that the alert gate evaluates.
    foreach ($limitedType in @('passiveScan-config', 'activeScan')) {
        $limitedJobs = @($jobs | Where-Object Type -EQ $limitedType)
        if ($limitedJobs.Count -eq 1 -and (Get-BoundedValue -Body $limitedJobs[0].Body -Key 'maxAlertsPerRule') -ne 0) {
            $errors.Add("$Name $limitedType must set maxAlertsPerRule to 0 so every instance reaches the gate.")
        }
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

        if ($urls.Count -gt 8) {
            $errors.Add("$Name requestor may seed at most 8 URLs; found $($urls.Count).")
        }

        # The requestor sends its URLs whether or not a context excludes them, so no seed may reach a reviewed exclusion.
        # Evaluate each seed against each exclusion with a synthetic loopback origin substituted for both variables.
        $probeOrigin = 'http://127.0.0.1:1'
        foreach ($url in $urls) {
            if (-not $url.StartsWith('${TARGET_URL}/', [StringComparison]::Ordinal)) {
                continue
            }

            $probeUrl = $probeOrigin + $url.Substring('${TARGET_URL}'.Length)
            foreach ($exclusion in $RequiredExclusions) {
                $exclusionRegex = $exclusion.Replace('${TARGET_URL_REGEX}', [regex]::Escape($probeOrigin))
                if ([regex]::IsMatch($probeUrl, $exclusionRegex)) {
                    $errors.Add("$Name requestor seed $url reaches the reviewed exclusion $exclusion.")
                }
            }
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
        elseif ($duration -lt 1 -or $duration -gt 2) {
            $errors.Add("$Name $boundedType maxDuration must be between 1 and 2 minutes; found $duration.")
        }
    }

    $spider = @($jobs | Where-Object Type -EQ 'spider')
    if ($spider.Count -eq 1) {
        # maxChildren 0 and maxDepth 0 mean unlimited in ZAP, so each crawl dimension needs an explicit positive bound.
        foreach ($bound in @(
                @{ Key = 'maxDepth'; Min = 1; Max = 5 },
                @{ Key = 'maxChildren'; Min = 1; Max = 20 },
                @{ Key = 'threadCount'; Min = 1; Max = 2 })) {
            $value = Get-BoundedValue -Body $spider[0].Body -Key $bound.Key
            if ($null -eq $value -or $value -lt $bound.Min -or $value -gt $bound.Max) {
                $errors.Add("$Name spider $($bound.Key) must be between $($bound.Min) and $($bound.Max).")
            }
        }

        if ($spider[0].Body -notmatch '(?m)^[ 	]+acceptCookies:[ 	]*false[ 	]*(?:#.*)?$') {
            $errors.Add("$Name spider must set acceptCookies to false.")
        }
    }

    if ($spider.Count -eq 1 -and $spider[0].Body -notmatch '(?m)^[ \t]+postForm:[ \t]*false[ \t]*(?:#.*)?$') {
        $errors.Add("$Name spider must set postForm to false.")
    }

    if ($spider.Count -eq 1) {
        foreach ($spiderUrl in @([regex]::Matches($spider[0].Body, '(?m)^[ \t]+url:[ \t]*(?<url>[^\r\n]*?)[ \t]*\r?$') | ForEach-Object { $_.Groups['url'].Value.Trim('"', "'") })) {
            if ($spiderUrl -cne '${TARGET_URL}/') {
                $errors.Add("$Name spider url '$spiderUrl' must be exactly `${TARGET_URL}/.")
            }
        }
    }

    if ($spider.Count -eq 1 -and $null -ne $contextName -and
        $spider[0].Body -notmatch "(?m)^[ \t]+context:[ \t]*$([regex]::Escape($contextName))[ \t]*$") {
        $errors.Add("$Name spider must use the discovery context.")
    }

    $active = @($jobs | Where-Object Type -EQ 'activeScan')
    if ($active.Count -eq 1) {
        $body = $active[0].Body

        $expectedActiveContext = if ($null -ne $activeContextName) { $activeContextName } else { $contextName }
        if ($null -ne $expectedActiveContext -and
            $body -notmatch "(?m)^[ \t]+context:[ \t]*$([regex]::Escape($expectedActiveContext))[ \t]*$") {
            $errors.Add("$Name activeScan must target the plan's own context ($expectedActiveContext).")
        }

        foreach ($bound in @(
                @{ Key = 'maxScanDurationInMins'; Min = 1; Max = 5 },
                @{ Key = 'maxRuleDurationInMins'; Min = 1; Max = 1 },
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

        # ZAP reads the allowlist only from the job's own policyDefinition mapping, so require that exact structure: the
        # job holds only 'parameters' and then 'policyDefinition', whose defaultThreshold and rules sit directly inside it.
        $jobKeys = @([regex]::Matches($body, '(?m)^[ ]{4}(?<key>[^ #\r\n][^:\r\n]*):') | ForEach-Object { $_.Groups['key'].Value })
        if (($jobKeys -join ',') -cne 'parameters,policyDefinition') {
            $errors.Add("$Name activeScan must contain exactly 'parameters' followed by 'policyDefinition'; found: $($jobKeys -join ', ').")
        }

        $policyStart = [regex]::Match($body, '(?m)^[ ]{4}policyDefinition:[ ]*\r?$')
        $policyBody = if ($policyStart.Success) { $body.Substring($policyStart.Index) } else { '' }
        $parameterBody = if ($policyStart.Success) { $body.Substring(0, $policyStart.Index) } else { $body }
        if ($parameterBody -match '(?m)^[^#\r\n]*\b(?:defaultThreshold|defaultStrength|rules|id)[ \t]*:') {
            $errors.Add("$Name activeScan policy settings must be inside policyDefinition.")
        }

        $policyKeys = @([regex]::Matches($policyBody, '(?m)^[ ]{6}(?<key>[^ #\r\n][^:\r\n]*):') | ForEach-Object { $_.Groups['key'].Value })
        if (@($policyKeys | Sort-Object) -join ',' -cne 'defaultStrength,defaultThreshold,rules') {
            $errors.Add("$Name activeScan policyDefinition must contain exactly defaultStrength, defaultThreshold, and rules.")
        }

        if ($policyBody -notmatch '(?m)^[ ]{6}defaultThreshold:[ ]*"off"[ \t]*(?:#.*)?\r?$') {
            $errors.Add("$Name activeScan policyDefinition must set defaultThreshold to `"off`" so only allowlisted rules run.")
        }

        # Strength sets how many attack requests each rule sends; the reviewed bound is low. Per-rule strength is not an
        # allowed rule setting, so this default applies to every rule.
        if ($policyBody -notmatch '(?m)^[ ]{6}defaultStrength:[ ]*low[ \t]*(?:#.*)?\r?$') {
            $errors.Add("$Name activeScan policyDefinition must set defaultStrength to low.")
        }

        $ruleIds = @([regex]::Matches($policyBody, '(?m)^[ ]{8}-[ ]+id:[ ]*(?<id>\S+)[ \t]*\r?$') | ForEach-Object { $_.Groups['id'].Value })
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

        # defaultThreshold is "off", so a rule without its own threshold, or with threshold off, is listed but disabled. A high
        # threshold keeps the rule on but suppresses lower-confidence findings, so only low or medium is accepted.
        $ruleEntries = [regex]::Matches($policyBody, '(?ms)^[ ]{8}-[ ]+id:[ ]*(?<id>\S+)[ \t]*\r?\n(?<body>(?:^[ ]{10}[^\r\n]*\r?\n?)*)')
        foreach ($entry in $ruleEntries) {
            $thresholds = @([regex]::Matches($entry.Groups['body'].Value, '(?m)^[ ]{10}threshold:[ ]*(?<value>\S+)[ \t]*\r?$') |
                ForEach-Object { $_.Groups['value'].Value.Trim('"', "'") })
            if ($thresholds.Count -ne 1 -or @('low', 'medium') -cnotcontains $thresholds[0]) {
                $errors.Add("$Name activeScan rule $($entry.Groups['id'].Value) must set an enabling threshold of low or medium.")
            }
        }

        foreach ($requiredRule in $RequiredActiveRules) {
            if ($ruleIds -cnotcontains $requiredRule) {
                $errors.Add("$Name activeScan must keep reviewed rule $requiredRule enabled.")
            }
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
  parameters:
    failOnError: true
    failOnWarning: false
    continueOnFailure: false
    progressToStdout: true
jobs:
  - type: passiveScan-config
    parameters:
      scanOnlyInScope: true
      maxAlertsPerRule: 0
  - type: requestor
    requests:
      - url: "${TARGET_URL}/sample/decision?password=zap-passive-canary"
        method: GET
  - type: spider
    parameters:
      context: self-test
      maxDuration: 1
      maxDepth: 5
      maxChildren: 20
      threadCount: 2
      acceptCookies: false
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
      maxAlertsPerRule: 0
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
    Test-Rejects ($valid.Replace("      maxScanDurationInMins: 5`n", "      maxScanDurationInMins: 5`n      maxScanDurationInMins: 30`n")) 'repeats .maxScanDurationInMins.|maxScanDurationInMins must be' 'a duplicate unbounded scan duration'
    Test-Rejects ($valid.Replace("      addQueryParam: false`n", "      addQueryParam: false`n      addQueryParam: true`n")) "repeats 'addQueryParam'" 'a duplicate unsafe flag'
    Test-Rejects ($valid.Replace("      defaultThreshold: `"off`"`n", "      defaultThreshold: `"off`"`n      defaultThreshold: medium`n")) "repeats 'defaultThreshold'" 'a duplicate default threshold'
    Test-Rejects ($valid.Replace("    policyDefinition:`n", '').Replace("      defaultStrength: low`n", "      defaultStrength: low`n")) "exactly 'parameters' followed by 'policyDefinition'|inside policyDefinition" 'policy settings moved under parameters'
    Test-Rejects ($valid.Replace("    policyDefinition:`n      defaultStrength: low`n      defaultThreshold: `"off`"`n      rules:`n        - id: 40012`n          threshold: medium`n", '')) "exactly 'parameters' followed by 'policyDefinition'" 'a missing policyDefinition'
    Test-Rejects ($valid.Replace("      rules:`n", "      other:`n        rules:`n")) 'exactly defaultStrength, defaultThreshold, and rules|allowlisted rules' 'rules nested away from policyDefinition'
    Test-Rejects ($valid.Replace("jobs:`n", "jobs:`n  - type: passiveScan-config`njobs:`n")) 'jobs exactly once|exactly, in order' 'a duplicate jobs list'
    Test-Rejects ($valid.Replace("      excludePaths:`n", "      includePaths:`n        - `".*`"`n      excludePaths:`n")) "repeats 'includePaths'" 'a duplicate includePaths key that widens scope'
    Test-Rejects ($valid.Replace("      excludePaths:`n", "      urls:`n        - `"`${TARGET_URL}/`"`n      excludePaths:`n")) "repeats 'urls'" 'a duplicate urls key'
    Test-Rejects ($valid.Replace("      excludePaths:`n", "      `"includePaths`":`n        - `".*`"`n      excludePaths:`n")) "repeats 'includePaths'" 'a quoted duplicate includePaths key'
    Test-Rejects ($valid.Replace("      excludePaths:`n", "      technology:`n        exclude: []`n      excludePaths:`n")) "unreviewed key 'technology'" 'an unreviewed context key'
    foreach ($rule in @('40043', '40047', '40046', '90023', '7', '40014', '90019', '90020', '90035')) {
        Test-Rejects ($valid.Replace('- id: 40012', "- id: $rule")) "unreviewed rule $rule" "unreviewed active rule $rule"
    }
    Test-Rejects ($valid.Replace("        - id: 40012`n", "        - id: 40012`n        - id: 40012`n")) 'more than once' 'a duplicated rule'
    Test-Rejects ($valid.Replace("          threshold: medium`n", "          threshold: `"off`"`n")) 'rule 40012 must set an enabling threshold' 'a listed rule switched off'
    Test-Rejects ($valid.Replace("          threshold: medium`n", "          threshold: off`n")) 'rule 40012 must set an enabling threshold' 'a listed rule switched off without quotes'
    Test-Rejects ($valid.Replace("          threshold: medium`n", '')) 'rule 40012 must set an enabling threshold' 'a listed rule left at the off default'
    Test-Rejects ($valid.Replace("          threshold: medium`n", "          threshold: high`n")) 'rule 40012 must set an enabling threshold' 'a listed rule desensitized to high'
    $missingRuleErrors = @(Get-PlanPolicyErrors -Text $valid -Name 'fixture' -RequiredExclusions @($exclusion) -RequiredActiveRules @('40012', '6'))
    if (-not ($missingRuleErrors -match 'must keep reviewed rule 6 enabled')) {
        throw "DAST plan validator self-test did not reject a dropped reviewed rule. Errors: $($missingRuleErrors -join ' | ')"
    }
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
    Test-Rejects ($valid.Replace("      context: self-test`n      maxDuration: 1", "      context: self-test`n      url: `"`${EVIL_URL}/`"`n      maxDuration: 1")) 'unsupported variable' 'a spider seeded from another variable'
    Test-Rejects ($valid.Replace("      context: self-test`n      maxDuration: 1", "      context: self-test`n      url: evil.invalid:80/`n      maxDuration: 1")) 'request seed' 'a spider seeded with a schemeless host'
    Test-Rejects ($valid.Replace("      urls:`n        - `"`${TARGET_URL}/`"", "      urls:`n        - `"`${TARGET_URL}/`"`n        - evil.invalid/")) 'request seed' 'an extra context seed'
    Test-Rejects ($valid.Replace('/zap/wrk/artifacts/dast/${REPORT_SLUG}/zap-urls.txt', '/zap/wrk/artifacts/dast/${HOME}/zap-urls.txt')) 'unsupported variable' 'an unsupported variable in a path'
    Test-Rejects ($valid.Replace("        - `"$exclusion`"`n", '')) 'reviewed exclusion' 'a dropped exclusion'
    Test-Rejects ($valid.Replace("        - `"$exclusion`"`n", "        - `"$exclusion`"`n        - `"^`${TARGET_URL_REGEX}/.*`"`n")) 'unreviewed exclusion' 'a broad extra exclusion that empties the active scan'
    Test-Rejects ($valid.Replace("        - `"$exclusion`"`n", "        - `"$exclusion`"`n        - .*`n")) 'double-quoted' 'an unquoted extra exclusion'
    Test-Rejects ($valid.Replace("        - `"$exclusion`"`n", "        - `"$exclusion`"`n        - `"$exclusion`"`n")) 'unique' 'a duplicated exclusion'
    Test-Rejects ($valid.Replace('"^${TARGET_URL_REGEX}(?:[/?#].*)?$"', '"${TARGET_URL_REGEX}.*"')) 'anchor' 'an unanchored include path'
    Test-Rejects ($valid.Replace('"^${TARGET_URL_REGEX}(?:[/?#].*)?$"', '"^${TARGET_URL}(?:[/?#].*)?$"')) 'regex-escaped' 'an include path with unescaped origin dots'
    Test-Rejects ($valid.Replace('"^${TARGET_URL_REGEX}/sample/consequential', '"^${TARGET_URL}/sample/consequential')) 'regex-escaped' 'an exclusion with unescaped origin dots'
    Test-Rejects ($valid.Replace("      excludePaths:", "        - `".*`"`n      excludePaths:")) 'exactly one includePaths' 'a broad extra include path'
    Test-Rejects ($valid.Replace('source: all', 'source: inscope')) 'export' 'an export limited to scope'
    Test-Rejects ($valid.Replace('scanOnlyInScope: true', 'scanOnlyInScope: false')) 'scanOnlyInScope' 'out-of-scope passive scanning'
    Test-Rejects ($valid.Replace("  parameters:`n    failOnError", "  proxy:`n    hostname: proxy.invalid`n    port: 8080`n  parameters:`n    failOnError")) "env must contain exactly 'contexts:' followed by 'parameters:'" 'an env proxy that reroutes scanner traffic'
    Test-Rejects ($valid.Replace("  parameters:`n    failOnError", "  vars:`n    OTHER: value`n  parameters:`n    failOnError")) "env must contain exactly 'contexts:' followed by 'parameters:'" 'unreviewed env vars'
    Test-Rejects ($valid.Replace("jobs:`n", "proxy: proxy.invalid`njobs:`n")) "top level must contain exactly 'env:' followed by 'jobs:'" 'an unreviewed top-level key'
    Test-Rejects ($valid.Replace('defaultStrength: low', 'defaultStrength: insane')) 'defaultStrength to low' 'an insane-strength active scan'
    Test-Rejects ($valid.Replace('defaultStrength: low', 'defaultStrength: "high"')) 'defaultStrength to low' 'a quoted high-strength active scan'
    Test-Rejects ($valid.Replace("        method: GET`n", "        method: GET`n      - url: `"`${TARGET_URL}/sample/consequential/execute`"`n        method: GET`n")) 'reaches the reviewed exclusion' 'a requestor seed on an excluded route'
    Test-Rejects ($valid.Replace("        method: GET`n", "        method: GET`n      - url: `"`${TARGET_URL}/sample/consequential?x=1`"`n        method: GET`n")) 'reaches the reviewed exclusion' 'a requestor seed with a query on an excluded route'
    Test-Rejects ($valid.Replace("        method: GET`n", ("        method: GET`n" + ((1..8 | ForEach-Object { "      - url: `"`${TARGET_URL}/seed$_`"`n        method: GET`n" }) -join '')))) 'at most 8 URLs' 'an oversized seed list'
    Test-Rejects ($valid.Replace('        - "${TARGET_URL}/"', '        - "${TARGET_URL}/sample/consequential"')) 'context URL' 'a context seeded on an excluded route'
    Test-Rejects ($valid.Replace("      context: self-test`n      maxDuration: 1", "      context: self-test`n      url: `"`${TARGET_URL}/sample/consequential`"`n      maxDuration: 1")) 'spider url' 'a spider started on an excluded route'
    Test-Rejects ($valid.Replace('    failOnError: true', '    failOnError: false')) 'env parameters must be exactly' 'job errors that do not fail the plan'
    Test-Rejects ($valid.Replace('    continueOnFailure: false', '    continueOnFailure: true')) 'env parameters must be exactly' 'a plan that continues after a failed job'
    Test-Rejects ($valid.Replace("    continueOnFailure: false`n", '')) 'env parameters must be exactly' 'a plan relying on the default failure handling'
    Test-Rejects ($valid.Replace("    progressToStdout: true`n", "    progressToStdout: true`n    continueOnFailure: true`n")) 'env parameters must be exactly|at most once' 'a duplicate failure-handling override'
    Test-Rejects ($valid.Replace("      context: self-test`n      maxScanDurationInMins", "      context: self-test`n      url: `"`${TARGET_URL}/sample/consequential`"`n      maxScanDurationInMins")) "setting 'url' outside its reviewed place" 'an active scan retargeted with url'
    Test-Rejects ($valid.Replace("      postForm: false`n", "      postForm: false`n      parseComments: true`n")) "spider job has setting 'parseComments' outside" 'an unreviewed spider option'
    Test-Rejects ($valid.Replace("      scanOnlyInScope: true`n", "      scanOnlyInScope: true`n      enableTags: true`n")) "setting 'enableTags' outside" 'an unreviewed passive option'
    Test-Rejects ($valid.Replace("      maxScanDurationInMins: 5`n", '').Replace("        - id: 40012`n", "        - id: 40012`n          maxScanDurationInMins: 5`n")) "setting 'maxScanDurationInMins' outside its reviewed place" 'a scan bound moved under a rule, leaving the scan unbounded'
    Test-Rejects ($valid.Replace("      addQueryParam: false`n", '').Replace("      defaultStrength: low`n", "      defaultStrength: low`n      addQueryParam: false`n")) "setting 'addQueryParam' outside its reviewed place" 'a safety flag moved into policyDefinition'
    Test-Rejects ($valid.Replace('maxChildren: 20', 'maxChildren: 0')) 'spider maxChildren must be between 1 and 20' 'an unlimited spider fan-out'
    Test-Rejects ($valid.Replace('maxDepth: 5', 'maxDepth: 0')) 'spider maxDepth must be between 1 and 5' 'an unlimited spider depth'
    Test-Rejects ($valid.Replace('threadCount: 2', 'threadCount: 10')) 'spider threadCount must be between 1 and 2' 'an excessive spider thread count'
    Test-Rejects ($valid.Replace("      threadCount: 2`n", '')) 'spider threadCount must be between 1 and 2' 'a spider relying on the default thread count'
    Test-Rejects ($valid.Replace('acceptCookies: false', 'acceptCookies: true')) 'acceptCookies to false' 'a spider that accepts cookies'
    Test-Rejects ($valid.Replace("      postForm: false`n", "        postForm: false`n")) "outside its reviewed place|non-canonical" 'a spider flag nested at the wrong depth'
    Test-Rejects ($valid.Replace('maxRuleDurationInMins: 1', 'maxRuleDurationInMins: 2')) 'maxRuleDurationInMins must be between 1 and 1' 'a rule duration above the documented minute'
    Test-Rejects ($valid.Replace("      scanOnlyInScope: true`n      maxAlertsPerRule: 0", "      scanOnlyInScope: true`n      maxAlertsPerRule: 1")) 'passiveScan-config must set maxAlertsPerRule' 'a capped passive alert count'
    Test-Rejects ($valid.Replace("      scanHeadersAllRequests: false`n      maxAlertsPerRule: 0`n", "      scanHeadersAllRequests: false`n")) 'activeScan must set maxAlertsPerRule' 'a missing active alert limit'
    Test-Rejects ($valid.Replace("        method: GET`n", "        method: GET`n  # a comment does not end the job`n        data: a=b`n")) 'bodies or custom headers' 'a seed body hidden after a comment'

    $activeOnly = '^${TARGET_URL_REGEX}/sample/stateful(?:[/?#].*)?$'
    $activeContext = @'
    - name: self-test-active
      urls:
        - "${TARGET_URL}/"
      includePaths:
        - "^${TARGET_URL_REGEX}(?:[/?#].*)?$"
      excludePaths:
        - "^${TARGET_URL_REGEX}/sample/consequential(?:[/?#].*)?$"
        - "^${TARGET_URL_REGEX}/sample/stateful(?:[/?#].*)?$"
'@
    $withActive = $valid.Replace("  parameters:`n    failOnError", ($activeContext.Replace("`r`n", "`n") + "`n  parameters:`n    failOnError")).Replace(
        "      context: self-test`n      maxScanDurationInMins",
        "      context: self-test-active`n      maxScanDurationInMins").Replace('scanOnlyInScope: true', 'scanOnlyInScope: false')
    $activeErrors = @(Get-PlanPolicyErrors -Text $withActive -Name 'with-active' -RequiredExclusions @($exclusion) -RequiredActiveExclusions @($activeOnly))
    if ($activeErrors.Count -ne 0) {
        throw "DAST plan validator self-test rejected the valid active-context fixture: $($activeErrors -join ' | ')"
    }

    foreach ($case in @(
            @{ Text = $valid; Expected = "'-active' context"; Message = 'a missing active context' },
            @{ Text = $withActive.Replace('        - "^${TARGET_URL_REGEX}/sample/stateful(?:[/?#].*)?$"' + "`n", ''); Expected = 'self-test-active must keep'; Message = 'a dropped active-only exclusion' },
            @{ Text = $withActive.Replace("      context: self-test-active`n      maxScanDurationInMins", "      context: self-test`n      maxScanDurationInMins"); Expected = 'own context'; Message = 'an active scan of the discovery context' },
            @{ Text = $withActive.Replace('- name: self-test-active', '- name: other'); Expected = 'must be named'; Message = 'a misnamed second context' },
            @{ Text = $withActive.Replace('scanOnlyInScope: false', 'scanOnlyInScope: true'); Expected = 'scanOnlyInScope to false'; Message = 'an active-only exclusion that silently drops passive analysis' },
            @{ Text = $withActive.Replace("        - `"$exclusion`"`n        - `"$activeOnly`"", "        - `"$activeOnly`""); Expected = 'self-test-active must keep the reviewed exclusion'; Message = 'an active context that drops a shared exclusion' }
        )) {
        $caseErrors = @(Get-PlanPolicyErrors -Text $case.Text -Name 'fixture' -RequiredExclusions @($exclusion) -RequiredActiveExclusions @($activeOnly))
        if (-not ($caseErrors -match $case.Expected)) {
            throw "DAST plan validator self-test did not reject $($case.Message). Errors: $($caseErrors -join ' | ')"
        }
    }

    $spiderDuration = [regex]::new('(?m)^      maxDuration: 1\r?\n')
    Test-Rejects ($spiderDuration.Replace($valid, '', 1)) 'bounded numeric maxDuration' 'a missing job duration'
    Test-Rejects ($valid.Replace('maxDuration: 1', 'maxDuration: unlimited')) 'bounded numeric maxDuration' 'a non-numeric job duration'
    Test-Rejects ($valid.Replace('maxDuration: 1', 'maxDuration: 3')) 'between 1 and 2' 'an excessive job duration'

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
    foreach ($errorMessage in Get-PlanPolicyErrors -Text $text -Name $planName -RequiredExclusions $script:RequiredExclusions[$planName] -RequiredActiveExclusions $script:RequiredActiveExclusions[$planName] -RequiredActiveRules $script:ApprovedActiveRules) {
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
