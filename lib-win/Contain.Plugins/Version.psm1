<#
.SYNOPSIS
    Contain.Plugins.Version - 'version' command plugin.
#>

Set-StrictMode -Version Latest

function Invoke-ContainVersion {
    param(
        [string]$RepoRoot,
        [hashtable]$Config,
        [string[]]$CommandArgs = @()
    )

    $version = $Config.Version
    Write-Output "contain $version"

    return 0
}

Register-Command -Command 'version' -PluginName 'version' -Handler 'Invoke-ContainVersion' `
    -Path 'lib-win/Contain.Plugins/Version.psm1' -ParallelSafe $true -MutatesState $false `
    -Description 'Print contain version'

Register-Plugin -PluginName 'version' -PluginType 'command' -Commands @('version') `
    -Path 'lib-win/Contain.Plugins/Version.psm1' -Handler 'Invoke-ContainVersion' `
    -ParallelSafe $true -MutatesState $false -Description 'Version command plugin'

Export-ModuleMember -Function Invoke-ContainVersion
