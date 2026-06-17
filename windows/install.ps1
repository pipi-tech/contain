#Requires -Version 7.0
<#
.SYNOPSIS
    contain Windows bootstrapper — sets up prerequisites and validates the environment.
.DESCRIPTION
    Run this script once from the repository root to verify your environment,
    create the local config override template, and initialise runtime data dirs.
.EXAMPLE
    pwsh -File windows/install.ps1
#>

[CmdletBinding()]
param(
    [switch]$AddToUserPath
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$RepoRoot = Split-Path -Parent $PSScriptRoot
$BinDir   = Join-Path $RepoRoot 'bin'

Write-Output "contain Windows install/verify"
Write-Output "  repo: $RepoRoot"
Write-Output ''

# ── PowerShell version check ─────────────────────────────────────────────
$psv = $PSVersionTable.PSVersion
if ($psv.Major -lt 7) {
    Write-Output "[FAIL] PowerShell 7+ required. Current: $($psv.ToString())"
    Write-Output "       Download from: https://github.com/PowerShell/PowerShell/releases"
    exit 1
}
Write-Output "[ok]   PowerShell $($psv.ToString())"

# ── Core file check ──────────────────────────────────────────────────────
$required = @(
    'bin/contain.ps1',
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
    if (Test-Path $full) {
        Write-Output "[ok]   $rel"
    } else {
        Write-Output "[MISS] $rel"
        $missing = $true
    }
}

if ($missing) {
    Write-Output ''
    Write-Output "[FAIL] Some required files are missing. Re-run the build or check the repo."
    exit 1
}

# ── Local config template ────────────────────────────────────────────────
$localDir  = Join-Path $RepoRoot 'config' 'local'
$localFile = Join-Path $localDir 'contain.windows.local.psd1'

if (-not (Test-Path $localDir)) {
    New-Item -ItemType Directory -Path $localDir -Force | Out-Null
}

if (-not (Test-Path $localFile)) {
    $template = @"
# contain Windows local config override
# This file is gitignored. Edit freely.
# Keys here override config/defaults/contain.windows.psd1

@{
    # WindowsMechanism = 'wsl'   # force a specific backend: wsl, docker, hyperv, auto
    # LogLevel = 'debug'

    Wsl = @{
        # DefaultDistro = 'Ubuntu'
        # TimeoutSeconds = 30
    }
}
"@
    [System.IO.File]::WriteAllText($localFile, $template, [System.Text.Encoding]::UTF8)
    Write-Output "[ok]   created config/local/contain.windows.local.psd1 (edit for your settings)"
} else {
    Write-Output "[ok]   config/local/contain.windows.local.psd1 already exists"
}

# ── Data directories ─────────────────────────────────────────────────────
$dataDirs = @(
    'data/events/streams',
    'data/timing/operation',
    'data/timing/architectural',
    'data/timing/workers',
    'data/timing/summaries',
    'data/registry/windows/commands',
    'data/registry/windows/plugins',
    'data/snaps/wsl'
)

foreach ($rel in $dataDirs) {
    $full = Join-Path $RepoRoot ($rel -replace '/', [System.IO.Path]::DirectorySeparatorChar)
    if (-not (Test-Path $full)) {
        New-Item -ItemType Directory -Path $full -Force | Out-Null
        Write-Output "[ok]   created $rel"
    }
}

# ── PATH integration ─────────────────────────────────────────────────────
Write-Output ''
Write-Output 'PATH integration:'

$userPath = [Environment]::GetEnvironmentVariable('Path', 'User')
$pathParts = @()
if ($userPath) {
    $pathParts = $userPath -split ';' | Where-Object { $_ }
}

$binOnPath = $false
foreach ($part in $pathParts) {
    if ([string]::Equals($part.TrimEnd('\'), $BinDir.TrimEnd('\'), [System.StringComparison]::OrdinalIgnoreCase)) {
        $binOnPath = $true
        break
    }
}

if ($binOnPath) {
    Write-Output "[ok]   bin directory already on user PATH"
} elseif ($AddToUserPath) {
    $newPath = if ($userPath) { "$userPath;$BinDir" } else { $BinDir }
    [Environment]::SetEnvironmentVariable('Path', $newPath, 'User')
    Write-Output "[ok]   added bin directory to user PATH"
    Write-Output "       restart your shell, then run: contain.cmd help"
} else {
    Write-Output "[skip] bin directory is not on user PATH"
    Write-Output "       add it with: pwsh -File windows/install.ps1 -AddToUserPath"
}

# ── Smoke test ───────────────────────────────────────────────────────────
Write-Output ''
Write-Output "Running smoke test..."
$out = & pwsh -File (Join-Path $RepoRoot 'bin' 'contain.ps1') version 2>&1
if ($LASTEXITCODE -eq 0) {
    Write-Output "[ok]   'contain version' -> $out"
} else {
    Write-Output "[FAIL] 'contain version' failed with exit code $LASTEXITCODE"
    exit 1
}

Write-Output ''
Write-Output "contain is ready. Run:"
Write-Output "  pwsh -File bin/contain.ps1 help"
Write-Output "  pwsh -File bin/contain.ps1 check"
Write-Output "  bin\contain.cmd help"
