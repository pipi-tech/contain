<#
.SYNOPSIS
    Contain.Plugins.Timing - 'timing' command plugin.
#>

Set-StrictMode -Version Latest

function Invoke-ContainTiming {
    param(
        [string]$RepoRoot,
        [hashtable]$Config,
        [string[]]$CommandArgs = @()
    )

    $group = if ($CommandArgs.Count -ge 1 -and $CommandArgs[0]) { $CommandArgs[0] } else { 'operation' }
    $limit = if ($CommandArgs.Count -ge 2 -and $CommandArgs[1]) { [int]$CommandArgs[1] } else { 20 }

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
