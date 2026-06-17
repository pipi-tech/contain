<#
.SYNOPSIS
    Example PowerShell profile additions for contain convenience aliases.
.DESCRIPTION
    Copy the relevant sections into your $PROFILE to add shell convenience.
    This file is NOT sourced automatically — it is an example only.

    Find your profile path: $PROFILE
    Edit it:                notepad $PROFILE
#>

# ---------------------------------------------------------------------------
# Set CONTAIN_ROOT to wherever you cloned the repo
# ---------------------------------------------------------------------------
$env:CONTAIN_ROOT = 'C:\path\to\your\contain-repo'

# ---------------------------------------------------------------------------
# contain wrapper function
# ---------------------------------------------------------------------------
function contain {
    param(
        [Parameter(Position = 0)]
        [string]$Command = 'help',

        [Parameter(Position = 1, ValueFromRemainingArguments)]
        [string[]]$Rest = @()
    )

    $script = Join-Path $env:CONTAIN_ROOT 'bin' 'contain.ps1'
    if (-not (Test-Path $script)) {
        Write-Error "contain: bin/contain.ps1 not found at $env:CONTAIN_ROOT"
        return 1
    }

    & pwsh -NoLogo -File $script $Command @Rest
    return $LASTEXITCODE
}

# ---------------------------------------------------------------------------
# Quick aliases
# ---------------------------------------------------------------------------
function clist { contain list }
function ccheck { contain check }

Write-Host "contain aliases loaded. Try: contain help" -ForegroundColor Cyan
