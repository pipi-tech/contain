<#
.SYNOPSIS
    Contain.Plugins.Status - 'status' command plugin.
#>

Set-StrictMode -Version Latest

function Invoke-ContainStatus {
    param(
        [string]$RepoRoot,
        [hashtable]$Config,
        [string[]]$CommandArgs = @()
    )

    if (-not $CommandArgs -or -not $CommandArgs[0]) {
        Write-Output "contain: missing required argument <target>"
        Write-Output "Usage: contain status <target>"
        return 1
    }

    $target = $CommandArgs[0]
    $route = Get-ContainTargetBackendActionGuard -RepoRoot $RepoRoot -NameOrId $target -Action 'status'
    if ($route.IsLogical -and -not $route.Allowed) { Write-Output "contain: $($route.Detail)"; return 1 }

    $backendsDir = Join-Path $RepoRoot 'lib-win' 'Contain.Backends'
    foreach ($be in @('Wsl', 'Docker', 'HyperV', 'Auto')) {
        $mp = Join-Path $backendsDir "$be.psm1"
        if (Test-Path $mp) { Import-Module $mp -Force -DisableNameChecking -ErrorAction SilentlyContinue }
    }

    $backend = if ($route.IsLogical) { $route.Engine } else { Get-ActiveBackend -Config $Config }
    $nativeTarget = if ($route.IsLogical) { $route.NativeId } else { $target }
    $displayTarget = if ($route.IsLogical) { $route.Name } else { $null }
    if (-not $backend) {
        Write-Output 'contain: no supported Windows backend available.'
        Write-Output "  Run 'contain check' to diagnose."
        return 1
    }

    switch ($backend) {
        'wsl'    { return Invoke-WslStatus -Target $nativeTarget -DisplayTarget $displayTarget -Config $Config }
        'docker' { if ($route.IsLogical) { Write-Output "contain: logical target '$target' uses unsupported Windows adapter 'docker'"; return 1 }; return Invoke-DockerStatus -Target $target -Config $Config }
        'hyperv' { if ($route.IsLogical) { Write-Output "contain: logical target '$target' uses unsupported Windows adapter 'hyperv'"; return 1 }; return Invoke-HyperVStatus -Target $target -Config $Config }
        default  { Write-Output "contain: unsupported Windows backend '$backend'"; return 1 }
    }
}

Register-Command -Command 'status' -PluginName 'status' -Handler 'Invoke-ContainStatus' `
    -Path 'lib-win/Contain.Plugins/Status.psm1' -ParallelSafe $true -MutatesState $false `
    -Description 'Show status for a workload target'

Register-Plugin -PluginName 'status' -PluginType 'command' -Commands @('status') `
    -Path 'lib-win/Contain.Plugins/Status.psm1' -Handler 'Invoke-ContainStatus' `
    -ParallelSafe $true -MutatesState $false -Description 'Status command plugin'

Export-ModuleMember -Function Invoke-ContainStatus
