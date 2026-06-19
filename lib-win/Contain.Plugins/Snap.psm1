<#
.SYNOPSIS
    Contain.Plugins.Snap - 'snap' command plugin.
#>

Set-StrictMode -Version Latest

function Invoke-ContainSnap {
    param(
        [string]$RepoRoot,
        [hashtable]$Config,
        [string[]]$CommandArgs = @()
    )

    if (-not $CommandArgs -or -not $CommandArgs[0]) {
        Write-Output "contain: missing required argument <target>"
        Write-Output "Usage: contain snap <target> [name]"
        return 1
    }

    $target   = $CommandArgs[0]
    $guard = Get-ContainTargetBackendActionGuard -RepoRoot $RepoRoot -NameOrId $target -Action 'snap'
    if ($guard.IsLogical -and -not $guard.Allowed) { Write-Output "contain: $($guard.Detail)"; return 1 }
    $snapName = if ($CommandArgs.Count -ge 2 -and $CommandArgs[1]) { $CommandArgs[1] } else { $null }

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
        'wsl'    { return Invoke-WslSnap    -Target $target -SnapName $snapName -RepoRoot $RepoRoot -Config $Config }
        'docker' { return Invoke-DockerSnap -Target $target -SnapName $snapName -RepoRoot $RepoRoot -Config $Config }
        'hyperv' { return Invoke-HyperVSnap -Target $target -SnapName $snapName -RepoRoot $RepoRoot -Config $Config }
        default  { Write-Output "contain: unknown backend '$backend'"; return 1 }
    }
}

Register-Command -Command 'snap' -PluginName 'snap' -Handler 'Invoke-ContainSnap' `
    -Path 'lib-win/Contain.Plugins/Snap.psm1' -ParallelSafe $false -MutatesState $true `
    -Description 'Create a snapshot/export of a workload target'

Register-Plugin -PluginName 'snap' -PluginType 'command' -Commands @('snap') `
    -Path 'lib-win/Contain.Plugins/Snap.psm1' -Handler 'Invoke-ContainSnap' `
    -ParallelSafe $false -MutatesState $true -Description 'Snap command plugin'

Export-ModuleMember -Function Invoke-ContainSnap
