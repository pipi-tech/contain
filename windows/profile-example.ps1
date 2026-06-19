<#
.SYNOPSIS
    Example PowerShell profile addition for the contain lazy loader.
.DESCRIPTION
    `contain init --mode shell` writes the equivalent loader line after user
    confirmation. This file remains an inspectable example.

    Find your profile path: $PROFILE
    Edit it:                notepad $PROFILE
#>

. 'C:\path\to\your\contain-repo\shell\contain.ps1'

# ---------------------------------------------------------------------------
# Quick aliases
# ---------------------------------------------------------------------------
function clist { contain list }
function ccheck { contain check }

Write-Host "contain aliases loaded. Try: contain help" -ForegroundColor Cyan
