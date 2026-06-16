<#
.SYNOPSIS
    Contain.Backends.Docker - Docker backend (detection-only in stage 1).
#>

Set-StrictMode -Version Latest

# ---------------------------------------------------------------------------
# Availability probe
# ---------------------------------------------------------------------------
function Test-DockerAvailable {
    $result = @{ Available = $false; Detail = '' }

    $dockerExe = Get-Command 'docker.exe' -ErrorAction SilentlyContinue
    if (-not $dockerExe) {
        $result.Detail = 'docker.exe not found in PATH'
        return $result
    }

    try {
        $info = & docker.exe info 2>&1
        if ($LASTEXITCODE -eq 0) {
            $result.Available = $true
            $result.Detail    = 'docker.exe found and daemon responding'
        } else {
            $result.Detail = 'docker.exe found but daemon unavailable or not responding'
        }
    }
    catch {
        $result.Detail = "docker.exe probe failed: $_"
    }

    return $result
}

# ---------------------------------------------------------------------------
# Stage 1: stub operations (not yet implemented)
# ---------------------------------------------------------------------------
function Invoke-DockerList   { param([hashtable]$Config); Write-Output 'contain: Docker backend not implemented in stage 1.'; return 1 }
function Invoke-DockerStatus { param([string]$Target, [hashtable]$Config); Write-Output 'contain: Docker backend not implemented in stage 1.'; return 1 }
function Invoke-DockerStart  { param([string]$Target, [hashtable]$Config); Write-Output 'contain: Docker backend not implemented in stage 1.'; return 1 }
function Invoke-DockerStop   { param([string]$Target, [hashtable]$Config); Write-Output 'contain: Docker backend not implemented in stage 1.'; return 1 }
function Invoke-DockerEnter  { param([string]$Target, [hashtable]$Config); Write-Output 'contain: Docker backend not implemented in stage 1.'; return 1 }
function Invoke-DockerSnap   { param([string]$Target, [string]$SnapName, [string]$RepoRoot, [hashtable]$Config); Write-Output 'contain: Docker backend not implemented in stage 1.'; return 1 }

Export-ModuleMember -Function Test-DockerAvailable, `
    Invoke-DockerList, Invoke-DockerStatus, Invoke-DockerStart, `
    Invoke-DockerStop, Invoke-DockerEnter, Invoke-DockerSnap

Export-ModuleMember -Function *
