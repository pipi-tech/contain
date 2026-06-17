<#
.SYNOPSIS
    Contain.Core.Registry - in-memory command/plugin registry with TSV persistence.

Command schema:
    command<TAB>plugin_name<TAB>handler<TAB>path<TAB>parallel_safe<TAB>mutates_state<TAB>description

Plugin schema:
    plugin_name<TAB>plugin_type<TAB>commands<TAB>hooks<TAB>path<TAB>handler<TAB>parallel_safe<TAB>mutates_state<TAB>description
#>

Set-StrictMode -Version Latest

$script:CommandRegistry = @{}
$script:PluginRegistry  = @{}

$script:CommandHeader = "command`tplugin_name`thandler`tpath`tparallel_safe`tmutates_state`tdescription"
$script:PluginHeader  = "plugin_name`tplugin_type`tcommands`thooks`tpath`thandler`tparallel_safe`tmutates_state`tdescription"

# ---------------------------------------------------------------------------
# Public: Register-Command
# ---------------------------------------------------------------------------
function Register-Command {
    param(
        [string]$Command,
        [string]$PluginName,
        [string]$Handler,
        [string]$Path,
        [bool]$ParallelSafe  = $true,
        [bool]$MutatesState  = $false,
        [string]$Description = ''
    )

    $script:CommandRegistry[$Command] = @{
        Command      = $Command
        PluginName   = $PluginName
        Handler      = $Handler
        Path         = $Path
        ParallelSafe = $ParallelSafe
        MutatesState = $MutatesState
        Description  = $Description
    }
}

# ---------------------------------------------------------------------------
# Public: Register-Plugin
# ---------------------------------------------------------------------------
function Register-Plugin {
    param(
        [string]$PluginName,
        [string]$PluginType  = 'command',
        [string[]]$Commands  = @(),
        [string[]]$Hooks     = @(),
        [string]$Path        = '',
        [string]$Handler     = '',
        [bool]$ParallelSafe  = $true,
        [bool]$MutatesState  = $false,
        [string]$Description = ''
    )

    $script:PluginRegistry[$PluginName] = @{
        PluginName   = $PluginName
        PluginType   = $PluginType
        Commands     = $Commands -join ','
        Hooks        = $Hooks -join ','
        Path         = $Path
        Handler      = $Handler
        ParallelSafe = $ParallelSafe
        MutatesState = $MutatesState
        Description  = $Description
    }
}

# ---------------------------------------------------------------------------
# Public: Get-Command (registry lookup)
# ---------------------------------------------------------------------------
function Get-RegisteredCommand {
    param([string]$Command)
    return $script:CommandRegistry[$Command]
}

# ---------------------------------------------------------------------------
# Public: Get-AllCommands
# ---------------------------------------------------------------------------
function Get-AllCommands {
    return $script:CommandRegistry.Values | Sort-Object Command
}

# ---------------------------------------------------------------------------
# Public: Get-AllPlugins
# ---------------------------------------------------------------------------
function Get-AllPlugins {
    return $script:PluginRegistry.Values | Sort-Object PluginName
}

# ---------------------------------------------------------------------------
# Public: Save-Registry (persist to TSV)
# ---------------------------------------------------------------------------
function Save-Registry {
    param([string]$RepoRoot)

    $cmdPath    = Join-Path $RepoRoot 'data' 'registry' 'windows' 'commands' 'commands.tsv'
    $pluginPath = Join-Path $RepoRoot 'data' 'registry' 'windows' 'plugins'  'plugins.tsv'

    # Commands TSV
    $lines = @($script:CommandHeader)
    foreach ($cmd in $script:CommandRegistry.Values | Sort-Object Command) {
        $ps = if ($cmd.ParallelSafe) { 'true' } else { 'false' }
        $ms = if ($cmd.MutatesState) { 'true' } else { 'false' }
        $lines += "$($cmd.Command)`t$($cmd.PluginName)`t$($cmd.Handler)`t$($cmd.Path)`t$ps`t$ms`t$($cmd.Description)"
    }
    [System.IO.File]::WriteAllText($cmdPath, ($lines -join "`n") + "`n", [System.Text.Encoding]::UTF8)

    # Plugins TSV
    $lines = @($script:PluginHeader)
    foreach ($p in $script:PluginRegistry.Values | Sort-Object PluginName) {
        $ps = if ($p.ParallelSafe) { 'true' } else { 'false' }
        $ms = if ($p.MutatesState) { 'true' } else { 'false' }
        $lines += "$($p.PluginName)`t$($p.PluginType)`t$($p.Commands)`t$($p.Hooks)`t$($p.Path)`t$($p.Handler)`t$ps`t$ms`t$($p.Description)"
    }
    [System.IO.File]::WriteAllText($pluginPath, ($lines -join "`n") + "`n", [System.Text.Encoding]::UTF8)
}

Export-ModuleMember -Function Register-Command, Register-Plugin, Get-RegisteredCommand, Get-AllCommands, Get-AllPlugins, Save-Registry
