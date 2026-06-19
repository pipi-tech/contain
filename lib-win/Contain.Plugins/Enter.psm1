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
    $guard = Get-ContainTargetBackendActionGuard -RepoRoot $RepoRoot -NameOrId $target -Action 'enter'
    if ($guard.IsLogical -and -not $guard.Allowed) { Write-Output "contain: $($guard.Detail)"; return 1 }
    $command = @()

    if ($CommandArgs.Count -gt 1) {
        $command = @($CommandArgs[1..($CommandArgs.Count - 1)])
    }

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
        'wsl'    { return Invoke-WslEnter    -Target $target -Command $command -Config $Config }
        'docker' { return Invoke-DockerEnter -Target $target -Config $Config }
        'hyperv' { return Invoke-HyperVEnter -Target $target -Config $Config }
        default  { Write-Output "contain: unknown backend '$backend'"; return 1 }
    }
}

Register-Command -Command 'enter' -PluginName 'enter' -Handler 'Invoke-ContainEnter' `
    -Path 'lib-win/Contain.Plugins/Enter.psm1' -ParallelSafe $false -MutatesState $false `
    -Description 'Open interactive shell into a workload target'

Register-Plugin -PluginName 'enter' -PluginType 'command' -Commands @('enter') `
    -Path 'lib-win/Contain.Plugins/Enter.psm1' -Handler 'Invoke-ContainEnter' `
    -ParallelSafe $false -MutatesState $false -Description 'Enter command plugin'

Export-ModuleMember -Function Invoke-ContainEnter
