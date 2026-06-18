#Requires -Version 7.0
<#
.SYNOPSIS
    Smoke tests for contain lazy loaders on Windows.
#>

[CmdletBinding()]
param()

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$RepoRoot = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)

Write-Output 'contain Windows lazy-loader tests'
Write-Output "  repo: $RepoRoot"
Write-Output ''

. (Join-Path $RepoRoot 'shell' 'contain.ps1')

$out = contain version 2>&1
if ($LASTEXITCODE -ne 0 -or -not (($out -join "`n").Contains('contain'))) {
    Write-Output '[FAIL] PowerShell lazy loader failed'
    Write-Output ($out -join "`n")
    exit 1
}
Write-Output '[PASS] PowerShell lazy loader'

$cmdOut = & cmd.exe /d /c "call `"$RepoRoot\shell\contain.cmd`" && doskey /macros" 2>&1
$cmdText = $cmdOut -join "`n"
if ($LASTEXITCODE -ne 0 -or -not $cmdText.Contains('contain=pwsh')) {
    Write-Output '[FAIL] cmd.exe lazy loader macro missing'
    Write-Output $cmdText
    exit 1
}
Write-Output '[PASS] cmd.exe lazy loader macro'

Write-Output ''
Write-Output 'PASS'
exit 0
