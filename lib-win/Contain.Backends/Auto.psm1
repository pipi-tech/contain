<#
.SYNOPSIS
    Contain.Backends.Auto - automatic backend selection.

    Priority order: WSL -> Docker -> Hyper-V -> unavailable.
#>

Set-StrictMode -Version Latest

function Import-ContainBackendDependencies {
    $backendDir = Split-Path -Parent $PSCommandPath

    foreach ($backend in @('Wsl', 'Docker', 'HyperV')) {
        $path = Join-Path $backendDir "$backend.psm1"

        if (Test-Path $path) {
            Import-Module $path -Force -DisableNameChecking -Scope Local
        }
    }
}

function Get-AutoBackend {
    param([hashtable]$Config)

    Import-ContainBackendDependencies

    $wsl = Test-WslAvailable
    if ($wsl.Available) { return 'wsl' }

    $docker = Test-DockerAvailable
    if ($docker.Available) { return 'docker' }

    $hv = Test-HyperVAvailable
    if ($hv.Available) { return 'hyperv' }

    return $null
}

function Get-ActiveBackend {
    param([hashtable]$Config)

    Import-ContainBackendDependencies

    $mech = $Config.WindowsMechanism

    if (-not $mech -or $mech -eq 'auto') {
        return Get-AutoBackend -Config $Config
    }

    return $mech
}

Export-ModuleMember -Function Get-AutoBackend, Get-ActiveBackend
