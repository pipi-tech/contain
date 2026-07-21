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
$outText = $out -join "`n"
if ($LASTEXITCODE -ne 0 -or -not $outText.Contains('contain') -or ($out | Where-Object { $_.ToString() -eq '0' })) {
    Write-Output '[FAIL] PowerShell lazy loader failed'
    Write-Output $outText
    exit 1
}
Write-Output '[PASS] PowerShell lazy loader'

$windowsPowerShell = Get-Command 'powershell.exe' -ErrorAction SilentlyContinue
if ($windowsPowerShell) {
    $loader = (Join-Path (Join-Path $RepoRoot 'shell') 'contain.ps1').Replace("'", "''")
    $legacyOut = & powershell.exe -NoLogo -NoProfile -Command ". '$loader'; contain-root" 2>&1
    if ($LASTEXITCODE -ne 0 -or -not (($legacyOut -join "`n").Contains($RepoRoot))) {
        Write-Output '[FAIL] Windows PowerShell 5.1 lazy loader failed'
        Write-Output ($legacyOut -join "`n")
        exit 1
    }
    Write-Output '[PASS] Windows PowerShell 5.1 lazy loader'
}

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
