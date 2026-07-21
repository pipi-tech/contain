<#
.SYNOPSIS
    Contain.Plugins.Start - 'start' command plugin.
#>

Set-StrictMode -Version Latest

function Invoke-ContainStart {
    param(
        [string]$RepoRoot,
        [hashtable]$Config,
        [string[]]$CommandArgs = @()
    )

    if (-not $CommandArgs -or -not $CommandArgs[0]) {
        Write-Output "contain: missing required argument <target>"
        Write-Output "Usage: contain start <target>"
        return 1
    }
    if ($CommandArgs.Count -gt 1) {
        Write-Output "contain start: unexpected argument '$($CommandArgs[1])'"
        Write-Output 'Usage: contain start <target>'
        if ($CommandArgs[1] -in @('wsl', 'docker', 'hyperv')) {
            Write-Output "  'start' only starts an existing target. To create one: contain setup $($CommandArgs[1]) <distribution> --name $($CommandArgs[0])"
        }
        return 1
    }

    $target = $CommandArgs[0]
    $route = Get-ContainTargetBackendActionGuard -RepoRoot $RepoRoot -NameOrId $target -Action 'start'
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
        'wsl'    { return Invoke-WslStart -Target $nativeTarget -DisplayTarget $displayTarget -Config $Config }
        'docker' { if ($route.IsLogical) { Write-Output "contain: logical target '$target' uses unsupported Windows adapter 'docker'"; return 1 }; return Invoke-DockerStart -Target $target -Config $Config }
        'hyperv' { if ($route.IsLogical) { Write-Output "contain: logical target '$target' uses unsupported Windows adapter 'hyperv'"; return 1 }; return Invoke-HyperVStart -Target $target -Config $Config }
        default  { Write-Output "contain: unsupported Windows backend '$backend'"; return 1 }
    }
}

Register-Command -Command 'start' -PluginName 'start' -Handler 'Invoke-ContainStart' `
    -Path 'lib-win/Contain.Plugins/Start.psm1' -ParallelSafe $false -MutatesState $true `
    -Description 'Start a workload target'

Register-Plugin -PluginName 'start' -PluginType 'command' -Commands @('start') `
    -Path 'lib-win/Contain.Plugins/Start.psm1' -Handler 'Invoke-ContainStart' `
    -ParallelSafe $false -MutatesState $true -Description 'Start command plugin'

Export-ModuleMember -Function Invoke-ContainStart
