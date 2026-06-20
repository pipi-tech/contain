<#
.SYNOPSIS
    Contain.Plugins.Enter - 'enter' command plugin.
#>

Set-StrictMode -Version Latest

function Invoke-ContainEnter {
    param(
        [string]$RepoRoot,
        [hashtable]$Config,
        [string[]]$CommandArgs = @()
    )

    if (-not $CommandArgs -or -not $CommandArgs[0]) {
        Write-Output "contain: missing required argument <target>"
        Write-Output "Usage: contain enter <target>"
        return 1
    }

    $target = $CommandArgs[0]
    $route = Get-ContainTargetBackendActionGuard -RepoRoot $RepoRoot -NameOrId $target -Action 'enter'
    if ($route.IsLogical -and -not $route.Allowed) { Write-Output "contain: $($route.Detail)"; return 1 }
    $command = @()

    if ($CommandArgs.Count -gt 1) {
        $command = @($CommandArgs[1..($CommandArgs.Count - 1)])
    }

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
        'wsl'    { return Invoke-WslEnter -Target $nativeTarget -DisplayTarget $displayTarget -Command $command -Config $Config }
        'docker' { if ($route.IsLogical) { Write-Output "contain: logical target '$target' uses unsupported Windows adapter 'docker'"; return 1 }; return Invoke-DockerEnter -Target $target -Config $Config }
        'hyperv' { if ($route.IsLogical) { Write-Output "contain: logical target '$target' uses unsupported Windows adapter 'hyperv'"; return 1 }; return Invoke-HyperVEnter -Target $target -Config $Config }
        default  { Write-Output "contain: unsupported Windows backend '$backend'"; return 1 }
    }
}

Register-Command -Command 'enter' -PluginName 'enter' -Handler 'Invoke-ContainEnter' `
    -Path 'lib-win/Contain.Plugins/Enter.psm1' -ParallelSafe $false -MutatesState $false `
    -Description 'Open interactive shell into a workload target'

Register-Plugin -PluginName 'enter' -PluginType 'command' -Commands @('enter') `
    -Path 'lib-win/Contain.Plugins/Enter.psm1' -Handler 'Invoke-ContainEnter' `
    -ParallelSafe $false -MutatesState $false -Description 'Enter command plugin'

Export-ModuleMember -Function Invoke-ContainEnter
