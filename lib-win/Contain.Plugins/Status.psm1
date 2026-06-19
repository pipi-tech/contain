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

    if (Test-ContainTargetExists -RepoRoot $RepoRoot -NameOrId $target) {
        return Invoke-ContainTargetStatus -RepoRoot $RepoRoot -Name $target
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
        'wsl'    { return Invoke-WslStatus    -Target $target -Config $Config }
        'docker' { return Invoke-DockerStatus -Target $target -Config $Config }
        'hyperv' { return Invoke-HyperVStatus -Target $target -Config $Config }
        default  { Write-Output "contain: unknown backend '$backend'"; return 1 }
    }
}

Register-Command -Command 'status' -PluginName 'status' -Handler 'Invoke-ContainStatus' `
    -Path 'lib-win/Contain.Plugins/Status.psm1' -ParallelSafe $true -MutatesState $false `
    -Description 'Show status for a workload target'

Register-Plugin -PluginName 'status' -PluginType 'command' -Commands @('status') `
    -Path 'lib-win/Contain.Plugins/Status.psm1' -Handler 'Invoke-ContainStatus' `
    -ParallelSafe $true -MutatesState $false -Description 'Status command plugin'

Export-ModuleMember -Function Invoke-ContainStatus
