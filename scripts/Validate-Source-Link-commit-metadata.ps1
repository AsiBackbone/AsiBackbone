<#
    Validates that the AsiBackbone packages published to nuget.org carry the Source Link
    repository metadata that README.md and SECURITY.md tell consumers to verify: a git
    repository type, this repository's URL, and a non-empty commit.

    Runtime behavior:
    - When no -Version value is supplied, the script validates the version declared by
      Directory.Build.props, so the default cannot drift away from the repository.
    - To validate a specific released package version, pass it explicitly, for example:
        ./scripts/Validate-Source-Link-commit-metadata.ps1 -Version '4.0.0'
    - nuget.org does not serve a package the moment it is pushed. Use
      -WaitForPublicationMinutes to poll until every package is downloadable; the
      default of 0 fails immediately, which is what a manual run of an
      already-published version wants.
    - Use -KeepArtifacts only when troubleshooting. By default, downloaded and extracted
      NuGet package verification artifacts are cleaned up before the script exits.
    - Use -VerifyRepositorySignature to also run `dotnet nuget verify --all -v n` on every
      downloaded package (#994). A package passes only when verification succeeds AND the
      verified primary signature is a repository signature for the nuget.org service index
      (https://api.nuget.org/v3/index.json) whose signing certificate subject is
      CN=NuGet.org Repository by Microsoft. A valid signature of any other type or signer
      fails. The checks match the English output of the NuGet client.
    - -SelfTest checks the repository-signature parser offline against recorded output,
      including author-signed, wrong-service-index, wrong-signer and failed-verification
      cases. CI runs it on every build.
    - Every failure is reported as a non-terminating error, so the table, the GitHub
      Actions job summary and the -ResultsPath JSON are always written; the script then
      exits non-zero.
#>

[CmdletBinding()]
param(
    [string]$Version,
    [int]$WaitForPublicationMinutes = 0,
    [switch]$KeepArtifacts,
    [switch]$VerifyRepositorySignature,
    [string]$ResultsPath,
    # Exercises the repository-signature parser against recorded NuGet client output, offline.
    [switch]$SelfTest
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$expectedRepositoryUrl = 'https://github.com/AsiBackbone/AsiBackbone'
$expectedServiceIndex = 'https://api.nuget.org/v3/index.json'
$expectedRepositorySignerPattern = '^CN=NuGet\.org Repository by Microsoft(,|$)'

function Get-RepositorySignatureFinding {
    <#
        Interprets `dotnet nuget verify --all -v n` output for one package. Returns a
        result whose Status is 'verified' only when the command succeeded and its primary
        signature is a nuget.org repository signature from the expected certificate.
    #>
    param(
        [Parameter(Mandatory = $true)][AllowEmptyCollection()][AllowEmptyString()][string[]]$Output,
        [Parameter(Mandatory = $true)][int]$ExitCode
    )

    $lines = @($Output | ForEach-Object { $_.TrimEnd() })
    $signatureType = $null
    $serviceIndex = $null
    $signerSubject = $null
    $signerSha256 = $null
    $owners = $null

    for ($index = 0; $index -lt $lines.Count; $index++) {
        $line = $lines[$index].Trim()

        if ($null -eq $signatureType -and $line -match '^Signature type:\s*(?<value>.+)$') {
            $signatureType = $Matches['value'].Trim()
        }
        elseif ($null -eq $serviceIndex -and $line -match '^Service index:\s*(?<value>.+)$') {
            $serviceIndex = $Matches['value'].Trim()
        }
        elseif ($null -eq $owners -and $line -match '^Owners:\s*(?<value>.+)$') {
            $owners = $Matches['value'].Trim()
        }
        elseif ($null -eq $signerSubject -and $line -match '^Verifying the repository primary signature with certificate:') {
            for ($next = $index + 1; $next -lt $lines.Count; $next++) {
                $detail = $lines[$next].Trim()
                if ($null -eq $signerSubject -and $detail -match '^Subject Name:\s*(?<value>.+)$') {
                    $signerSubject = $Matches['value'].Trim()
                }
                elseif ($null -eq $signerSha256 -and $detail -match '^SHA256 hash:\s*(?<value>[0-9A-Fa-f]{64})$') {
                    $signerSha256 = $Matches['value'].ToUpperInvariant()
                }
                elseif ($detail -match '^(Timestamp:|Verifying |Signature type:)') {
                    break
                }
            }
        }
    }

    $problems = [System.Collections.Generic.List[string]]::new()
    if ($ExitCode -ne 0) { $problems.Add("dotnet nuget verify exited with code $ExitCode") }
    if ($signatureType -cne 'Repository') { $problems.Add("primary signature type is '$signatureType', not 'Repository'") }
    if ($serviceIndex -cne $expectedServiceIndex) { $problems.Add("service index is '$serviceIndex', not '$expectedServiceIndex'") }
    if ([string]::IsNullOrWhiteSpace($signerSubject) -or $signerSubject -notmatch $expectedRepositorySignerPattern) {
        $problems.Add("repository signing certificate subject is '$signerSubject', not CN=NuGet.org Repository by Microsoft")
    }

    [pscustomobject]@{
        Status = $(if ($problems.Count -eq 0) { 'verified' } else { 'failed' })
        SignatureType = $signatureType
        ServiceIndex = $serviceIndex
        SignerSubject = $signerSubject
        SignerSha256 = $signerSha256
        Owners = $owners
        Problems = @($problems)
    }
}
$repoRoot = Split-Path -Parent $PSScriptRoot

function Get-DeclaredVersion {
    $propsPath = Join-Path $repoRoot 'Directory.Build.props'

    if (-not (Test-Path -LiteralPath $propsPath -PathType Leaf)) {
        throw "Directory.Build.props was not found at $propsPath; pass -Version explicitly."
    }

    [xml]$props = Get-Content -LiteralPath $propsPath -Raw

    $properties = @($props.Project.PropertyGroup.ChildNodes | Where-Object {
        $_.NodeType -eq [System.Xml.XmlNodeType]::Element
    })

    $prefix = @($properties | Where-Object { $_.Name -eq 'VersionPrefix' } | Select-Object -First 1)
    if ($prefix.Count -eq 0) {
        throw "VersionPrefix was not found in Directory.Build.props; pass -Version explicitly."
    }

    $prefixValue = $prefix[0].InnerText.Trim()
    $suffix = @($properties | Where-Object { $_.Name -eq 'VersionSuffix' } | Select-Object -First 1)
    $suffixValue = if ($suffix.Count -eq 0) { '' } else { $suffix[0].InnerText.Trim() }

    if ([string]::IsNullOrWhiteSpace($suffixValue)) {
        return $prefixValue
    }

    return "$prefixValue-$suffixValue"
}

function Save-PublishedPackage {
    <#
        Downloads a published package, tolerating the delay between `dotnet nuget push`
        and nuget.org serving the package from the flat container.
    #>
    param(
        [Parameter(Mandatory = $true)][string]$Uri,
        [Parameter(Mandatory = $true)][string]$OutFile,
        [Parameter(Mandatory = $true)][datetime]$Deadline
    )

    $delaySeconds = 15

    while ($true) {
        try {
            Invoke-WebRequest -Uri $Uri -OutFile $OutFile
            return
        }
        catch {
            if ((Get-Date) -ge $Deadline) {
                throw
            }

            Write-Host "Package is not downloadable yet ($Uri); retrying in $delaySeconds second(s)."
            Start-Sleep -Seconds $delaySeconds
        }
    }
}

if ($SelfTest) {
    # Recorded from `dotnet nuget verify --all -v n` for AsiBackbone.Core 7.5.6 from nuget.org (#994).
    $repositorySigned = @(
        'Verifying AsiBackbone.Core.7.5.6'
        'Signature Hash Algorithm: SHA256'
        ''
        'Signature type: Repository'
        'Service index: https://api.nuget.org/v3/index.json'
        'Owners: CDCavell'
        'Verifying the repository primary signature with certificate:'
        '  Subject Name: CN=NuGet.org Repository by Microsoft, O=NuGet.org Repository by Microsoft, L=Redmond, S=Washington, C=US'
        '  SHA1 hash: C72FE7739A9EECB8EC1E4F596DB3BB74039B1DE2'
        '  SHA256 hash: 1F4B311D9ACC115C8DC8018B5A49E00FCE6DA8E2855F9F014CA6F34570BC482D'
        '  Issued by: CN=DigiCert Trusted G4 Code Signing RSA4096 SHA384 2021 CA1, O="DigiCert, Inc.", C=US'
        'Timestamp: 11/27/2026 9:35:49 PM'
        "Verifying repository primary signature's timestamp with timestamping service certificate:"
        '  Subject Name: CN=DigiCert SHA256 RSA4096 Timestamp Responder 2026 1, O="DigiCert, Inc.", C=US'
        ''
        "Successfully verified package 'AsiBackbone.Core.7.5.6'."
    )

    $cases = @(
        @{ Name = 'nuget.org repository signature'; Output = $repositorySigned; ExitCode = 0; Expected = 'verified' }
        @{ Name = 'non-zero exit code'; Output = $repositorySigned; ExitCode = 1; Expected = 'failed' }
        @{ Name = 'author primary signature'; Output = @($repositorySigned | ForEach-Object { $_ -replace '^Signature type: Repository$', 'Signature type: Author' -replace '^Verifying the repository primary signature', 'Verifying the author primary signature' }); ExitCode = 0; Expected = 'failed' }
        @{ Name = 'other service index'; Output = @($repositorySigned | ForEach-Object { $_ -replace 'https://api\.nuget\.org/v3/index\.json', 'https://feed.example.test/v3/index.json' }); ExitCode = 0; Expected = 'failed' }
        @{ Name = 'other repository signer'; Output = @($repositorySigned | ForEach-Object { $_ -replace 'CN=NuGet\.org Repository by Microsoft, O=', 'CN=Example Repository, O=' }); ExitCode = 0; Expected = 'failed' }
        @{ Name = 'lookalike repository signer'; Output = @($repositorySigned | ForEach-Object { $_ -replace 'CN=NuGet\.org Repository by Microsoft, O=', 'CN=NuGet.org Repository by Microsoft Evil, O=' }); ExitCode = 0; Expected = 'failed' }
        @{ Name = 'unsigned package'; Output = @('Verifying AsiBackbone.Core.7.5.6', 'NU3004: The package is not signed.'); ExitCode = 1; Expected = 'failed' }
        @{ Name = 'no output'; Output = @(); ExitCode = 0; Expected = 'failed' }
    )

    foreach ($case in $cases) {
        $finding = Get-RepositorySignatureFinding -Output $case.Output -ExitCode $case.ExitCode
        if ($finding.Status -cne $case.Expected) {
            throw "Repository-signature self-test '$($case.Name)' expected '$($case.Expected)' but got '$($finding.Status)' ($($finding.Problems -join '; '))."
        }
    }

    $verifiedFinding = Get-RepositorySignatureFinding -Output $repositorySigned -ExitCode 0
    if ($verifiedFinding.SignerSha256 -cne '1F4B311D9ACC115C8DC8018B5A49E00FCE6DA8E2855F9F014CA6F34570BC482D' -or $verifiedFinding.Owners -cne 'CDCavell') {
        throw 'Repository-signature self-test did not record the signer certificate SHA-256 hash and owners.'
    }

    Write-Host "Repository-signature self-test passed ($($cases.Count) cases)."
    return
}

if ([string]::IsNullOrWhiteSpace($Version)) {
    $Version = Get-DeclaredVersion
    Write-Host "No -Version supplied; validating the version declared by Directory.Build.props: $Version."
}

Write-Host "Validating Source Link repository metadata for AsiBackbone $Version on nuget.org."

$sdkVersion = $null
$platform = $null
if ($VerifyRepositorySignature) {
    $sdkVersion = (& dotnet --version).Trim()
    if ($LASTEXITCODE -ne 0 -or [string]::IsNullOrWhiteSpace($sdkVersion)) {
        throw 'The .NET SDK is required for -VerifyRepositorySignature, but `dotnet --version` failed.'
    }

    $platform = "$([System.Runtime.InteropServices.RuntimeInformation]::OSDescription) $([System.Runtime.InteropServices.RuntimeInformation]::OSArchitecture)"
    Write-Host "Verifying NuGet.org repository signatures with .NET SDK $sdkVersion on $platform."
}

$deadline = (Get-Date).AddMinutes($WaitForPublicationMinutes)

$packageIds = @(
    'AsiBackbone.Core',
    'AsiBackbone.DependencyInjection',
    'AsiBackbone.Storage.InMemory',
    'AsiBackbone.EntityFrameworkCore',
    'AsiBackbone.AspNetCore',
    'AsiBackbone.Testing',
    'AsiBackbone.Templates',
    'AsiBackbone.Analyzers',
    'AsiBackbone.OpenTelemetry',
    'AsiBackbone.Signing.LocalDevelopment',
    'AsiBackbone.Signing.ManagedKey'
)

$workRoot = Join-Path $PWD "nuget-sourcelink-check-$Version"
$exitCode = 0
$results = @()

try {
    Remove-Item -LiteralPath $workRoot -Recurse -Force -ErrorAction SilentlyContinue
    New-Item -ItemType Directory -Path $workRoot | Out-Null

    $results = foreach ($packageId in $packageIds) {
        $idLower = $packageId.ToLowerInvariant()

        $packageDirectory = Join-Path $workRoot $packageId
        New-Item -ItemType Directory -Path $packageDirectory | Out-Null

        $nupkgPath = Join-Path $workRoot "$packageId.$Version.nupkg"
        $zipPath = Join-Path $workRoot "$packageId.$Version.zip"

        $packageUrl = "https://api.nuget.org/v3-flatcontainer/$idLower/$Version/$idLower.$Version.nupkg"

        Save-PublishedPackage -Uri $packageUrl -OutFile $nupkgPath -Deadline $deadline
        Copy-Item -LiteralPath $nupkgPath -Destination $zipPath -Force
        Expand-Archive -LiteralPath $zipPath -DestinationPath $packageDirectory -Force

        $nuspecPath = Get-ChildItem -LiteralPath $packageDirectory -Filter '*.nuspec' -Recurse |
            Select-Object -First 1

        if ($null -eq $nuspecPath) {
            throw "No .nuspec found in $packageId $Version."
        }

        [xml]$nuspec = Get-Content -LiteralPath $nuspecPath.FullName -Raw

        $metadataNode = $nuspec.SelectSingleNode("/*[local-name()='package']/*[local-name()='metadata']")
        if ($null -eq $metadataNode) {
            throw "No nuspec metadata node found in $packageId $Version."
        }

        $repositoryNode = $metadataNode.SelectSingleNode("*[local-name()='repository']")
        if ($null -eq $repositoryNode) {
            throw "No repository metadata found in $packageId $Version."
        }

        $repositoryType = $repositoryNode.GetAttribute('type')
        $repositoryUrl = $repositoryNode.GetAttribute('url')
        $repositoryCommit = $repositoryNode.GetAttribute('commit')

        $repositorySignature = 'not checked'
        $signatureFinding = $null
        $verifyOutput = @()
        if ($VerifyRepositorySignature) {
            # Native stderr must not become a terminating error; the exit code and the
            # parsed signature details decide.
            $previousPreference = $ErrorActionPreference
            $ErrorActionPreference = 'Continue'
            try {
                $verifyOutput = @(& dotnet nuget verify --all $nupkgPath -v n 2>&1 | ForEach-Object { "$_" })
                $verifyExitCode = $LASTEXITCODE
            }
            finally {
                $ErrorActionPreference = $previousPreference
            }

            $signatureFinding = Get-RepositorySignatureFinding -Output $verifyOutput -ExitCode $verifyExitCode
            $repositorySignature = $signatureFinding.Status
        }

        [pscustomobject]@{
            PackageId = $packageId
            RepositoryType = $repositoryType
            RepositoryUrl = $repositoryUrl
            RepositoryCommit = $repositoryCommit
            HasCommit = -not [string]::IsNullOrWhiteSpace($repositoryCommit)
            TypeMatches = $repositoryType -eq 'git'
            UrlMatches = $repositoryUrl -eq $expectedRepositoryUrl
            RepositorySignature = $repositorySignature
            SignatureFinding = $signatureFinding
            VerifyOutput = $verifyOutput
        }
    }

    foreach ($result in $results) {
        if (-not $result.TypeMatches) {
            Write-Error "$($result.PackageId) repository type expected 'git' but found '$($result.RepositoryType)'." -ErrorAction Continue
            $exitCode = 1
        }

        if (-not $result.UrlMatches) {
            Write-Error "$($result.PackageId) repository URL expected '$expectedRepositoryUrl' but found '$($result.RepositoryUrl)'." -ErrorAction Continue
            $exitCode = 1
        }

        if (-not $result.HasCommit) {
            Write-Error "$($result.PackageId) repository commit metadata was empty." -ErrorAction Continue
            $exitCode = 1
        }

        if ($VerifyRepositorySignature -and $result.RepositorySignature -ne 'verified') {
            $result.VerifyOutput | ForEach-Object { Write-Host "  $_" }
            Write-Error "$($result.PackageId) $Version from nuget.org does not carry a verified nuget.org repository signature: $($result.SignatureFinding.Problems -join '; ')." -ErrorAction Continue
            $exitCode = 1
        }
    }

    $results | Select-Object PackageId, RepositoryType, RepositoryUrl, RepositoryCommit, RepositorySignature | Format-Table -AutoSize

    if ($VerifyRepositorySignature) {
        $report = [ordered]@{
            version = $Version
            source = 'https://api.nuget.org/v3-flatcontainer/'
            command = 'dotnet nuget verify --all -v n <package>.nupkg'
            requirement = "Primary signature type Repository, service index $expectedServiceIndex, signing certificate subject CN=NuGet.org Repository by Microsoft"
            sdkVersion = $sdkVersion
            platform = $platform
            verifiedUtc = (Get-Date).ToUniversalTime().ToString('yyyy-MM-ddTHH:mm:ssZ')
            packages = @($results | ForEach-Object {
                [ordered]@{
                    packageId = $_.PackageId
                    repositorySignature = $_.RepositorySignature
                    signatureType = $(if ($_.SignatureFinding) { $_.SignatureFinding.SignatureType } else { $null })
                    serviceIndex = $(if ($_.SignatureFinding) { $_.SignatureFinding.ServiceIndex } else { $null })
                    signerSubject = $(if ($_.SignatureFinding) { $_.SignatureFinding.SignerSubject } else { $null })
                    signerSha256 = $(if ($_.SignatureFinding) { $_.SignatureFinding.SignerSha256 } else { $null })
                    owners = $(if ($_.SignatureFinding) { $_.SignatureFinding.Owners } else { $null })
                    problems = $(if ($_.SignatureFinding) { @($_.SignatureFinding.Problems) } else { @() })
                }
            })
        }

        if (-not [string]::IsNullOrWhiteSpace($ResultsPath)) {
            $report | ConvertTo-Json -Depth 5 | Set-Content -LiteralPath $ResultsPath -Encoding utf8
            Write-Host "NuGet.org repository-signature results: $ResultsPath"
        }

        if (-not [string]::IsNullOrWhiteSpace($env:GITHUB_STEP_SUMMARY)) {
            $summary = [System.Collections.Generic.List[string]]::new()
            $summary.Add("### NuGet.org repository signatures for AsiBackbone $Version")
            $summary.Add('')
            $summary.Add("Checked with ``dotnet nuget verify --all -v n`` using .NET SDK $sdkVersion on $platform. A package passes only with a verified primary repository signature for ``$expectedServiceIndex`` from CN=NuGet.org Repository by Microsoft.")
            $summary.Add('')
            $summary.Add('| Package | Repository signature |')
            $summary.Add('| --- | --- |')
            foreach ($result in $results) {
                $detail = if ($result.RepositorySignature -eq 'verified') { $result.RepositorySignature } else { "$($result.RepositorySignature): $(@($result.SignatureFinding.Problems) -join '; ')" }
                $summary.Add("| $($result.PackageId) $Version | $detail |")
            }

            $summary -join "`n" | Add-Content -LiteralPath $env:GITHUB_STEP_SUMMARY -Encoding utf8
        }
    }
}
finally {
    if (-not $KeepArtifacts) {
        Remove-Item -LiteralPath $workRoot -Recurse -Force -ErrorAction SilentlyContinue
    }
}

if ($exitCode -ne 0) {
    exit $exitCode
}
