#Requires -Version 7.0
<#
.SYNOPSIS
    contain Windows-native CLI entrypoint.
.DESCRIPTION
    PowerShell 7+ entrypoint for contain. Manages isolated workloads via WSL,
    Docker, or Hyper-V backends. Run from any directory.
.EXAMPLE
    pwsh -File bin/contain.ps1 help
    pwsh -File bin/contain.ps1 version
    pwsh -File bin/contain.ps1 check
#>

[CmdletBinding()]
param(
    [Parameter(Position = 0)]
    [Alias('h')]
    [string]$Command = 'help',

    [Parameter(Position = 1, ValueFromRemainingArguments)]
    [string[]]$Args = @()
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

if ($Command -in @('--help', '-help', '-h', '/?')) {
    $Command = 'help'
}

$ScriptDir = Split-Path -Parent $MyInvocation.MyCommand.Path
$RepoRoot  = Split-Path -Parent $ScriptDir

$CoreDir = Join-Path $RepoRoot 'lib-win' 'Contain.Core'

foreach ($mod in @('Loader', 'Events', 'Timing', 'Registry', 'Plugins')) {
    $modPath = Join-Path $CoreDir "$mod.psm1"
    if (-not (Test-Path $modPath)) {
        Write-Error "contain: core module not found: $modPath"
        exit 1
    }

    Import-Module $modPath -Force -DisableNameChecking -Global
}

Initialize-ContainCore -RepoRoot $RepoRoot

$global:CONTAIN_LAST_EXIT_CODE = 0
Invoke-ContainCommand -Command $Command -Args $Args

if ($null -eq $global:CONTAIN_LAST_EXIT_CODE) {
    exit 0
}

exit ([int]$global:CONTAIN_LAST_EXIT_CODE)
