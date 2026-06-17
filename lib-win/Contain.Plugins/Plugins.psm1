<#
.SYNOPSIS
    Contain.Plugins.Plugins - 'plugins' command plugin.
#>

Set-StrictMode -Version Latest

function Invoke-ContainPlugins {
    param(
        [string]$RepoRoot,
        [hashtable]$Config,
        [string[]]$CommandArgs = @()
    )

    Write-Output "contain plugins (Windows native)"
    Write-Output ''

    $commands = Get-AllCommands
    $plugins  = Get-AllPlugins

    Write-Output "Registered commands ($($commands.Count)):"
    if ($commands.Count -eq 0) {
        Write-Output '  (none)'
    } else {
        $fmt = "  {0,-16} {1,-28} {2}"
        Write-Output ($fmt -f 'command', 'plugin', 'description')
        Write-Output ("  {0,-16} {1,-28} {2}" -f ('─' * 14), ('─' * 26), ('─' * 30))
        foreach ($cmd in $commands) {
            Write-Output ($fmt -f $cmd.Command, $cmd.PluginName, $cmd.Description)
        }
    }

    Write-Output ''
    Write-Output "Registered plugins ($($plugins.Count)):"
    if ($plugins.Count -eq 0) {
        Write-Output '  (none)'
    } else {
        $fmt = "  {0,-20} {1,-12} {2}"
        Write-Output ($fmt -f 'plugin', 'type', 'description')
        Write-Output ("  {0,-20} {1,-12} {2}" -f ('─' * 18), ('─' * 10), ('─' * 30))
        foreach ($p in $plugins) {
            Write-Output ($fmt -f $p.PluginName, $p.PluginType, $p.Description)
        }
    }

    Write-Output ''
    Write-Output 'Backends:'
    Write-Output '  wsl      (stage 1: fully wired)'
    Write-Output '  docker   (stage 1: detection only)'
    Write-Output '  hyperv   (stage 1: detection only)'
    Write-Output '  auto     (selects best available)'

    return 0
}

Register-Command -Command 'plugins' -PluginName 'plugins' -Handler 'Invoke-ContainPlugins' `
    -Path 'lib-win/Contain.Plugins/Plugins.psm1' -ParallelSafe $true -MutatesState $false `
    -Description 'List registered Windows commands and plugins'

Register-Plugin -PluginName 'plugins' -PluginType 'command' -Commands @('plugins') `
    -Path 'lib-win/Contain.Plugins/Plugins.psm1' -Handler 'Invoke-ContainPlugins' `
    -ParallelSafe $true -MutatesState $false -Description 'Plugins listing command'

Export-ModuleMember -Function Invoke-ContainPlugins
