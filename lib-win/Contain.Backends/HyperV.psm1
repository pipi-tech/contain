<#
.SYNOPSIS
    Contain.Backends.HyperV - Hyper-V backend (detection-only in stage 1).
#>

Set-StrictMode -Version Latest

# ---------------------------------------------------------------------------
# Availability probe
# ---------------------------------------------------------------------------
function Test-HyperVAvailable {
    $result = @{ Available = $false; Detail = '' }

    try {
        $mod = Get-Module -ListAvailable -Name 'Hyper-V' -ErrorAction SilentlyContinue
        if ($mod) {
            # Module present; check if we can actually call a cmdlet (requires privilege)
            Import-Module 'Hyper-V' -ErrorAction SilentlyContinue
            $vms = Get-VM -ErrorAction SilentlyContinue
            if ($null -ne $vms) {
                $result.Available = $true
                $result.Detail    = "Hyper-V module available ($($vms.Count) VM(s))"
            } else {
                $result.Available = $true
                $result.Detail    = 'Hyper-V module available (0 VMs or insufficient privileges to list)'
            }
        } else {
            $result.Detail = 'Hyper-V module unavailable on this host'
        }
    }
    catch {
        $result.Detail = "Hyper-V probe failed: $_"
    }

    return $result
}

# ---------------------------------------------------------------------------
# Stage 1: stub operations (detection only)
# ---------------------------------------------------------------------------
function Invoke-HyperVList   { param([hashtable]$Config); Write-Output 'contain: Hyper-V backend not implemented in stage 1.'; return 1 }
function Invoke-HyperVStatus { param([string]$Target, [hashtable]$Config); Write-Output 'contain: Hyper-V backend not implemented in stage 1.'; return 1 }
function Invoke-HyperVStart  { param([string]$Target, [hashtable]$Config); Write-Output 'contain: Hyper-V backend not implemented in stage 1.'; return 1 }
function Invoke-HyperVStop   { param([string]$Target, [hashtable]$Config); Write-Output 'contain: Hyper-V backend not implemented in stage 1.'; return 1 }
function Invoke-HyperVEnter  { param([string]$Target, [hashtable]$Config); Write-Output 'contain: Hyper-V backend not implemented in stage 1.'; return 1 }
function Invoke-HyperVSnap   { param([string]$Target, [string]$SnapName, [string]$RepoRoot, [hashtable]$Config); Write-Output 'contain: Hyper-V backend not implemented in stage 1.'; return 1 }

Export-ModuleMember -Function Test-HyperVAvailable, `
    Invoke-HyperVList, Invoke-HyperVStatus, Invoke-HyperVStart, `
    Invoke-HyperVStop, Invoke-HyperVEnter, Invoke-HyperVSnap

Export-ModuleMember -Function *
