<#
.SYNOPSIS
    Contain.Plugins.Events - 'events' command plugin.
#>

Set-StrictMode -Version Latest

function Invoke-ContainEvents {
    param(
        [string]$RepoRoot,
        [hashtable]$Config,
        [string[]]$CommandArgs = @()
    )

    $group = if ($CommandArgs.Count -ge 1 -and $CommandArgs[0]) { $CommandArgs[0] } else { 'operations' }
    $limit = if ($CommandArgs.Count -ge 2 -and $CommandArgs[1]) { [int]$CommandArgs[1] } else { 20 }

    Show-ContainEvents -RepoRoot $RepoRoot -Stream $group -Limit $limit

    return 0
}

Register-Command -Command 'events' -PluginName 'events' -Handler 'Invoke-ContainEvents' `
    -Path 'lib-win/Contain.Plugins/Events.psm1' -ParallelSafe $true -MutatesState $false `
    -Description 'Display event stream'

Register-Plugin -PluginName 'events' -PluginType 'command' -Commands @('events') `
    -Path 'lib-win/Contain.Plugins/Events.psm1' -Handler 'Invoke-ContainEvents' `
    -ParallelSafe $true -MutatesState $false -Description 'Events display command plugin'

Export-ModuleMember -Function Invoke-ContainEvents
