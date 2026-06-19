#Requires -Version 7.0
<#
.SYNOPSIS
    Verify contain and configure shell or PATH access on Windows.
.EXAMPLE
    pwsh -File windows/install.ps1
.EXAMPLE
    pwsh -File windows/install.ps1 -Mode Shell -DryRun
.EXAMPLE
    pwsh -File windows/install.ps1 -Mode Path -Yes
#>

[CmdletBinding()]
param(
    [ValidateSet('Prompt', 'Shell', 'Path')]
    [string]$Mode = 'Prompt',
    [switch]$Yes,
    [switch]$DryRun,
    [switch]$AddToUserPath
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$RepoRoot = Split-Path -Parent $PSScriptRoot
$BinDir = Join-Path $RepoRoot 'bin'
$LoaderPath = Join-Path $RepoRoot 'shell' 'contain.ps1'
$script:ContainSetupApplied = $false
$InteractiveSetup = $Mode -eq 'Prompt'

if ($AddToUserPath) {
    $Mode = 'Path'
    $Yes = $true
}

function Confirm-ContainSetup {
    param([string]$SelectedMode)

    if ($DryRun -or $Yes) {
        return $true
    }

    $answer = Read-Host "Apply this $($SelectedMode.ToLowerInvariant()) setup? [y/N]"
    return $answer -match '^(?i:y|yes)$'
}

function Get-ContainProfilePath {
    if ($env:CONTAIN_PROFILE_PATH) {
        return $env:CONTAIN_PROFILE_PATH
    }

    return $PROFILE.CurrentUserAllHosts
}

function Add-ContainProfileLine {
    param(
        [string]$ProfilePath,
        [string]$Line
    )

    if ((Test-Path -LiteralPath $ProfilePath) -and
        ((Get-Content -LiteralPath $ProfilePath) -contains $Line)) {
        Write-Output "[ok]   profile already contains: $Line"
        return
    }

    if ($DryRun) {
        Write-Output "[plan] append to $ProfilePath"
        Write-Output "       $Line"
        return
    }

    $profileDir = Split-Path -Parent $ProfilePath
    if (-not (Test-Path -LiteralPath $profileDir)) {
        New-Item -ItemType Directory -Path $profileDir -Force | Out-Null
    }

    Add-Content -LiteralPath $ProfilePath -Value @('', $Line)
    Write-Output "[ok]   updated $ProfilePath"
}

function Invoke-ContainShellSetup {
    $profilePath = Get-ContainProfilePath
    $escapedLoader = $LoaderPath.Replace("'", "''")
    $loaderLine = ". '$escapedLoader'"

    Write-Output 'Shell setup plan:'
    Write-Output "  profile: $profilePath"
    Write-Output "  loader:  $LoaderPath"
    Write-Output "  undo:    remove the contain loader line from $profilePath"
    Write-Output ''

    if (-not (Confirm-ContainSetup -SelectedMode 'Shell')) {
        Write-Output 'contain setup cancelled.'
        return
    }

    Add-ContainProfileLine -ProfilePath $profilePath -Line $loaderLine
    $script:ContainSetupApplied = $true
}

function Invoke-ContainPathSetup {
    Write-Output 'PATH setup plan:'
    Write-Output "  directory: $BinDir"
    Write-Output '  scope:     current Windows user'
    Write-Output '  undo:      remove this directory from the user PATH'
    Write-Output ''

    if (-not (Confirm-ContainSetup -SelectedMode 'Path')) {
        Write-Output 'contain setup cancelled.'
        return
    }

    $userPath = [Environment]::GetEnvironmentVariable('Path', 'User')
    $pathParts = if ($userPath) { @($userPath -split ';' | Where-Object { $_ }) } else { @() }
    $binOnPath = $false

    foreach ($part in $pathParts) {
        if ([string]::Equals($part.TrimEnd('\'), $BinDir.TrimEnd('\'), [System.StringComparison]::OrdinalIgnoreCase)) {
            $binOnPath = $true
            break
        }
    }

    if ($binOnPath) {
        Write-Output '[ok]   bin directory already on user PATH'
    } elseif ($DryRun) {
        Write-Output "[plan] add to user PATH: $BinDir"
    } else {
        $newPath = if ($userPath) { "$userPath;$BinDir" } else { $BinDir }
        [Environment]::SetEnvironmentVariable('Path', $newPath, 'User')
        Write-Output '[ok]   added bin directory to user PATH'
    }

    $script:ContainSetupApplied = $true
}

Write-Output 'contain Windows install/verify'
Write-Output "  repo: $RepoRoot"
Write-Output ''

$psv = $PSVersionTable.PSVersion
Write-Output "[ok]   PowerShell $($psv.ToString())"

$required = @(
    'bin/contain.ps1',
    'bin/contain.cmd',
    'shell/contain.ps1',
    'config/defaults/contain.windows.psd1',
    'lib-win/Contain.Core/Loader.psm1',
    'lib-win/Contain.Core/Events.psm1',
    'lib-win/Contain.Core/Timing.psm1',
    'lib-win/Contain.Core/Registry.psm1',
    'lib-win/Contain.Core/Plugins.psm1',
    'lib-win/Contain.Backends/Wsl.psm1',
    'lib-win/Contain.Backends/Auto.psm1'
)

$missing = $false
foreach ($rel in $required) {
    $full = Join-Path $RepoRoot $rel
    if (Test-Path -LiteralPath $full) {
        Write-Output "[ok]   $rel"
    } else {
        Write-Output "[MISS] $rel"
        $missing = $true
    }
}

if ($missing) {
    Write-Output '[FAIL] Some required files are missing.'
    exit 1
}

$localDir = Join-Path $RepoRoot 'config' 'local'
$localFile = Join-Path $localDir 'contain.windows.local.psd1'
if (-not $DryRun) {
    if (-not (Test-Path -LiteralPath $localDir)) {
        New-Item -ItemType Directory -Path $localDir -Force | Out-Null
    }

    if (-not (Test-Path -LiteralPath $localFile)) {
        $template = @"
# contain Windows local config override
@{
    Wsl = @{}
}
"@
        [System.IO.File]::WriteAllText($localFile, $template, [System.Text.Encoding]::UTF8)
        Write-Output '[ok]   created config/local/contain.windows.local.psd1'
    } else {
        Write-Output '[ok]   config/local/contain.windows.local.psd1 already exists'
    }
} else {
    Write-Output '[plan] verify/create config/local/contain.windows.local.psd1'
}

if ($Mode -eq 'Prompt') {
    Write-Output ''
    Write-Output 'Persistence model:'
    Write-Output '  1) shell  Add one inspectable lazy-loader line to your PowerShell profile.'
    Write-Output '  2) path   Add the contain bin directory to your user PATH.'
    Write-Output '  q) cancel'
    $choice = Read-Host 'Select [1/2/q]'
    switch ($choice) {
        { $_ -in @('1', 'shell') } { $Mode = 'Shell'; break }
        { $_ -in @('2', 'path') } { $Mode = 'Path'; break }
        default {
            Write-Output 'contain setup cancelled.'
            exit 0
        }
    }
}

switch ($Mode) {
    'Shell' { Invoke-ContainShellSetup }
    'Path' { Invoke-ContainPathSetup }
}

if (-not $script:ContainSetupApplied) {
    exit 0
}

Write-Output ''
Write-Output 'Verification:'
& pwsh -NoLogo -NoProfile -File (Join-Path $RepoRoot 'bin' 'contain.ps1') version
if ($LASTEXITCODE -ne 0) { exit 1 }
& pwsh -NoLogo -NoProfile -File (Join-Path $RepoRoot 'bin' 'contain.ps1') check
if ($LASTEXITCODE -ne 0) { exit 1 }

Write-Output ''
Write-Output 'contain setup complete. Restart the shell or reload its profile.'

if ($InteractiveSetup -and -not $DryRun) {
    Write-Output ''
    Write-Output 'Discovery is separately authorized from setup.'
    & pwsh -NoLogo -NoProfile -File (Join-Path $RepoRoot 'bin' 'contain.ps1') discover breadth
    exit $LASTEXITCODE
}
