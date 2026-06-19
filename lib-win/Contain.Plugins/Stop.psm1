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
    $guard = Get-ContainTargetBackendActionGuard -RepoRoot $RepoRoot -NameOrId $target -Action 'stop'
    if ($guard.IsLogical -and -not $guard.Allowed) { Write-Output "contain: $($guard.Detail)"; return 1 }

    $backendsDir = Join-Path $RepoRoot 'lib-win' 'Contain.Backends'
    foreach ($be in @('Wsl', 'Docker', 'HyperV', 'Auto')) {
        $mp = Join-Path $backendsDir "$be.psm1"
        if (Test-Path $mp) { Import-Module $mp -Force -DisableNameChecking -ErrorAction SilentlyContinue }
    }

    $backend = Get-ActiveBackend -Config $Config
    if (-not $backend) {
        Write-Output 'contain: no supported Windows backend available.'
        Write-Output "  Run 'contain check' to diagnose."
        return 1
    }

    switch ($backend) {
        'wsl'    { return Invoke-WslStop    -Target $target -Config $Config }
        'docker' { return Invoke-DockerStop -Target $target -Config $Config }
        'hyperv' { return Invoke-HyperVStop -Target $target -Config $Config }
        default  { Write-Output "contain: unknown backend '$backend'"; return 1 }
    }
}

Register-Command -Command 'stop' -PluginName 'stop' -Handler 'Invoke-ContainStop' `
    -Path 'lib-win/Contain.Plugins/Stop.psm1' -ParallelSafe $false -MutatesState $true `
    -Description 'Stop a workload target'

Register-Plugin -PluginName 'stop' -PluginType 'command' -Commands @('stop') `
    -Path 'lib-win/Contain.Plugins/Stop.psm1' -Handler 'Invoke-ContainStop' `
    -ParallelSafe $false -MutatesState $true -Description 'Stop command plugin'

Export-ModuleMember -Function Invoke-ContainStop
