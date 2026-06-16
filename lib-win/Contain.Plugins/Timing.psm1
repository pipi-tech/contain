<#
.SYNOPSIS
    Contain.Plugins.Timing - 'timing' command plugin.
#>

Set-StrictMode -Version Latest

function Invoke-ContainTiming {
    param(
        [string]$RepoRoot,
        [hashtable]$Config,
        [string[]]$Args = @()
    )

    $group = if ($Args.Count -ge 1 -and $Args[0]) { $Args[0] } else { 'operation' }
    $limit = if ($Args.Count -ge 2 -and $Args[1]) { [int]$Args[1] } else { 20 }

    Show-ContainTiming -RepoRoot $RepoRoot -Group $group -Limit $limit

    return 0
}

Register-Command -Command 'timing' -PluginName 'timing' -Handler 'Invoke-ContainTiming' `
    -Path 'lib-win/Contain.Plugins/Timing.psm1' -ParallelSafe $true -MutatesState $false `
    -Description 'Display timing stream'

Register-Plugin -PluginName 'timing' -PluginType 'command' -Commands @('timing') `
    -Path 'lib-win/Contain.Plugins/Timing.psm1' -Handler 'Invoke-ContainTiming' `
    -ParallelSafe $true -MutatesState $false -Description 'Timing display command plugin'

Export-ModuleMember -Function Invoke-ContainTiming
