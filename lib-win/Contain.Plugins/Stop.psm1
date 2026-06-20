<#
.SYNOPSIS
    Contain.Plugins.Stop - 'stop' command plugin.
#>

Set-StrictMode -Version Latest

function Invoke-ContainStop {
    param(
        [string]$RepoRoot,
        [hashtable]$Config,
        [string[]]$CommandArgs = @()
    )

    if (-not $CommandArgs -or -not $CommandArgs[0]) {
        Write-Output "contain: missing required argument <target>"
        Write-Output "Usage: contain stop <target>"
        return 1
    }

    $target = $CommandArgs[0]
    $route = Get-ContainTargetBackendActionGuard -RepoRoot $RepoRoot -NameOrId $target -Action 'stop'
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
        'wsl'    { return Invoke-WslStop -Target $nativeTarget -DisplayTarget $displayTarget -Config $Config }
        'docker' { if ($route.IsLogical) { Write-Output "contain: logical target '$target' uses unsupported Windows adapter 'docker'"; return 1 }; return Invoke-DockerStop -Target $target -Config $Config }
        'hyperv' { if ($route.IsLogical) { Write-Output "contain: logical target '$target' uses unsupported Windows adapter 'hyperv'"; return 1 }; return Invoke-HyperVStop -Target $target -Config $Config }
        default  { Write-Output "contain: unsupported Windows backend '$backend'"; return 1 }
    }
}

Register-Command -Command 'stop' -PluginName 'stop' -Handler 'Invoke-ContainStop' `
    -Path 'lib-win/Contain.Plugins/Stop.psm1' -ParallelSafe $false -MutatesState $true `
    -Description 'Stop a workload target'

Register-Plugin -PluginName 'stop' -PluginType 'command' -Commands @('stop') `
    -Path 'lib-win/Contain.Plugins/Stop.psm1' -Handler 'Invoke-ContainStop' `
    -ParallelSafe $false -MutatesState $true -Description 'Stop command plugin'

Export-ModuleMember -Function Invoke-ContainStop
