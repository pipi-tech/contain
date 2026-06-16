<#
.SYNOPSIS
    Contain.Plugins.Events - 'events' command plugin.
#>

Set-StrictMode -Version Latest

function Invoke-ContainEvents {
    param(
        [string]$RepoRoot,
        [hashtable]$Config,
        [string[]]$Args = @()
    )

    $group = if ($Args.Count -ge 1 -and $Args[0]) { $Args[0] } else { 'operations' }
    $limit = if ($Args.Count -ge 2 -and $Args[1]) { [int]$Args[1] } else { 20 }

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
