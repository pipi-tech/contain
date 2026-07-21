<#
.SYNOPSIS
    Lazy loader for contain in PowerShell profiles.
.DESCRIPTION
    Dot-source this file from $PROFILE to define a `contain` function without
    modifying PATH.

    Example:
        . C:\Users\you\tools\contain\shell\contain.ps1
#>

Set-StrictMode -Version Latest

$global:CONTAIN_ROOT = Split-Path -Parent $PSScriptRoot

function global:contain {
    [CmdletBinding()]
    param(
        [Parameter(ValueFromRemainingArguments = $true)]
        [string[]]$ContainArgs = @()
    )

    # Windows PowerShell 5.1 does not support Join-Path's AdditionalChildPath
    # positional parameter. Keep the profile loader compatible even though the
    # CLI itself runs under PowerShell 7.
    $entrypoint = Join-Path (Join-Path $global:CONTAIN_ROOT 'bin') 'contain.ps1'
    if (-not (Test-Path $entrypoint)) {
        Write-Error "contain: Windows entrypoint not found at $entrypoint"
        return 1
    }

    & pwsh -NoLogo -NoProfile -File $entrypoint @ContainArgs
    return
}

function global:contain-root {
    Write-Output $global:CONTAIN_ROOT
}
