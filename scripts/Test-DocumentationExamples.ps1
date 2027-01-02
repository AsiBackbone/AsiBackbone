#requires -Version 7.4
<#
.SYNOPSIS
Checks that the C# examples in the covered documentation pages compile against this repository's source.

.DESCRIPTION
Each C# block in a covered page must appear unchanged between "// Begin example <page>:<number>" and
"// End example" comments in samples/DocumentationExamples. C# allows using directives only at the top of a file, so a
region lists those at the start of its block as comments, and the file must contain each one. The project is then built,
so a missing API member fails the check.

The examples are compiled, not run.

.PARAMETER SelfTest
Proves that the check fails for changed, added and missing examples, and for an example that uses a missing member.

.PARAMETER NoRestore
Skips the locked restore. Use it after the solution has been restored.
#>
[CmdletBinding()]
param(
    [switch]$SelfTest,
    [switch]$NoRestore
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'
$PSNativeCommandUseErrorActionPreference = $false

# CONTRIBUTING.md lists these pages. Update both together.
$coveredPages = @(
    'README.md'
    'docs/articles/quickstart-api-gating.md'
    'docs/articles/aspnetcore-endpoint-governance.md'
    'docs/articles/add-asibackbone-builder-facade.md'
    'docs/articles/aspnetcore-integration-boundary.md'
)
$repositoryRoot = Split-Path -Parent $PSScriptRoot
$projectDirectory = Join-Path $repositoryRoot 'samples/DocumentationExamples'
$project = Join-Path $projectDirectory 'AsiBackbone.Samples.DocumentationExamples.csproj'

function Get-NormalizedText {
    param([Parameter(Mandatory)][string]$Path)

    [System.IO.File]::ReadAllText($Path).Replace("`r`n", "`n")
}

function Get-Failures {
    # Returns one message for each difference between the pages and the example files.
    param(
        [Parameter(Mandatory)][System.Collections.IDictionary]$Pages,
        [Parameter(Mandatory)][System.Collections.IDictionary]$Sources
    )

    $examples = @{}
    foreach ($name in $Sources.Keys) {
        $usings = @([regex]::Matches($Sources[$name], '(?m)^using [\w.]+;$') | ForEach-Object Value)
        $pattern = '(?ms)^( *)// Begin example (\S+)\n(.*?)\n\1// End example$'
        foreach ($region in [regex]::Matches($Sources[$name], $pattern)) {
            $key = $region.Groups[2].Value
            if ($examples.ContainsKey($key)) { "Example $key appears more than once."; continue }
            $content = $region.Groups[3].Value -replace "(?m)^$($region.Groups[1].Value)", ''
            $parts = [regex]::Match($content, '(?s)^((?:// using [\w.]+;\n)*)(.*)$')
            $listed = $parts.Groups[1].Value -replace '(?m)^// ', ''
            $examples[$key] = @{ Code = $parts.Groups[2].Value; Usings = $listed; File = $name }
            foreach ($using in $listed.Split("`n", [StringSplitOptions]::RemoveEmptyEntries)) {
                if ($usings -cnotcontains $using) { "$name lists '$using' for example $key but does not contain it." }
            }
        }
    }

    foreach ($page in $Pages.Keys) {
        $text = $Pages[$page]
        $blocks = @([regex]::Matches($text, '(?ims)^[ \t]*(`{3,}|~{3,})[ \t]*(?:csharp|cs|c#)(?=[ \t\n])[^\n]*\n(.*?)\n[ \t]*\1[ \t]*$'))
        if ($blocks.Count -eq 0) { "$page has no C# examples." }

        $number = 0
        foreach ($block in $blocks) {
            $number++
            $key = "${page}:$number"
            $line = $text.Substring(0, $block.Index).Split("`n").Count
            $example = $examples[$key]
            if ($null -eq $example) {
                "The C# example at ${page}:$line has no region '$key' in samples/DocumentationExamples."
                continue
            }

            $examples.Remove($key)
            $parts = [regex]::Match($block.Groups[2].Value, '(?s)^((?:using [\w.]+;\n)*)\n*(.*)$')
            if ($example.Usings -cne $parts.Groups[1].Value -or $example.Code -cne $parts.Groups[2].Value) {
                "The C# example at ${page}:$line differs from region '$key' in $($example.File). Make the same change in both places."
            }
        }
    }

    foreach ($key in $examples.Keys) { "Region '$key' in $($examples[$key].File) has no example in a covered page." }
}

function Invoke-Build {
    # Returns the exit code and output. $ExtraFile is compiled with the project.
    param([string]$ExtraFile)

    $arguments = @('build', $project, '--configuration', 'Release', '--no-restore')
    if ($ExtraFile) { $arguments += "-p:DocumentationExampleFixture=$ExtraFile" }
    $output = @(& dotnet @arguments 2>&1 | ForEach-Object { "$_" })
    @{ ExitCode = $LASTEXITCODE; Output = $output -join [Environment]::NewLine }
}

$pages = [ordered]@{}
foreach ($page in $coveredPages) { $pages[$page] = Get-NormalizedText (Join-Path $repositoryRoot $page) }
$sources = [ordered]@{}
foreach ($file in Get-ChildItem -LiteralPath $projectDirectory -Filter '*.cs' -File) {
    $sources[$file.Name] = Get-NormalizedText $file.FullName
}

if (-not $NoRestore) {
    & dotnet restore $project --locked-mode -p:Configuration=Release
    if ($LASTEXITCODE -ne 0) { throw 'Could not restore the documentation examples.' }
}

if ($SelfTest) {
    $page = 'docs/articles/quickstart-api-gating.md'
    $text = $pages[$page]
    $fence = '```'
    $cases = [ordered]@{
        'a changed example' = @($text.Replace('.EmitGovernanceAudit();', '.EmitAudit();'), 'differs from region')
        'a removed using directive' = @($text.Replace("using AsiBackbone.Core.Audit;`n", ''), 'differs from region')
        'a using directive that only another example has' = @(
            $text.Replace("${fence}csharp`n.Mark", "${fence}csharp`nusing AsiBackbone.AspNetCore.Endpoints;`n`n.Mark"), 'differs from region')
        'an added example' = @("$text`n${fence}csharp`nvar added = 1;`n$fence`n", 'has no region')
        'a removed example' = @($text.Substring(0, $text.LastIndexOf("${fence}csharp")), 'has no example in a covered page')
        'a page without examples' = @('No code.', 'has no C# examples')
    }
    foreach ($case in $cases.GetEnumerator()) {
        $changed = [ordered]@{}
        foreach ($name in $pages.Keys) { $changed[$name] = $pages[$name] }
        $changed[$page] = $case.Value[0]
        $failures = @(Get-Failures -Pages $changed -Sources $sources)
        if (-not ($failures -match [regex]::Escape($case.Value[1]))) {
            throw "The check did not report $($case.Key). Reported: $($failures -join ' ')"
        }
        Write-Host "Passed: the check reports $($case.Key)"
    }

    $fixture = Join-Path ([System.IO.Path]::GetTempPath()) "MissingMember-$([guid]::NewGuid().ToString('N')).cs"
    try {
        Set-Content -LiteralPath $fixture -Value @'
using AsiBackbone.AspNetCore.DependencyInjection;

internal static class MissingMember
{
    internal static void Register(IServiceCollection services) => services.AddAsiBackboneMissingMember();
}
'@
        $build = Invoke-Build -ExtraFile $fixture
        if ($build.ExitCode -eq 0 -or $build.Output -notmatch 'error CS1061: .*AddAsiBackboneMissingMember') {
            throw "An example with a missing API member should fail with CS1061.`n$($build.Output)"
        }
        Write-Host 'Passed: an example with a missing API member fails to compile'
    }
    finally {
        Remove-Item -LiteralPath $fixture -Force -ErrorAction Ignore
    }

    Write-Host 'Documentation example self-test passed.'
    exit 0
}

$failures = @(Get-Failures -Pages $pages -Sources $sources)
if ($failures.Count -gt 0) { throw ($failures -join [Environment]::NewLine) }

$build = Invoke-Build
if ($build.ExitCode -ne 0) { throw "The documentation examples do not compile.`n$($build.Output)" }

$count = ($sources.Values | ForEach-Object { [regex]::Matches($_, '(?m)^ *// Begin example ').Count } | Measure-Object -Sum).Sum
Write-Host "Documentation examples passed: $count C# examples in $($pages.Count) pages match and compile."
exit 0
