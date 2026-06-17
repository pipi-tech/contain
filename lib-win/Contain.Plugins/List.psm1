<#
.SYNOPSIS
    Contain.Plugins.List - 'list' command plugin.
#>

Set-StrictMode -Version Latest

function Invoke-ContainList {
    param(
        [string]$RepoRoot,
        [hashtable]$Config,
        [string[]]$CommandArgs = @()
    )

    # Load backends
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
        'wsl'    { return Invoke-WslList   -Config $Config }
        'docker' { return Invoke-DockerList -Config $Config }
        'hyperv' { return Invoke-HyperVList -Config $Config }
        default  {
            Write-Output "contain: unknown backend '$backend'"
            return 1
        }
    }
}

Register-Command -Command 'list' -PluginName 'list' -Handler 'Invoke-ContainList' `
    -Path 'lib-win/Contain.Plugins/List.psm1' -ParallelSafe $true -MutatesState $false `
    -Description 'List workloads for active backend/mechanism'

Register-Plugin -PluginName 'list' -PluginType 'command' -Commands @('list') `
    -Path 'lib-win/Contain.Plugins/List.psm1' -Handler 'Invoke-ContainList' `
    -ParallelSafe $true -MutatesState $false -Description 'List command plugin'

Export-ModuleMember -Function Invoke-ContainList
