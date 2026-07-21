<#
.SYNOPSIS
    Contain.Plugins.Help - 'help' command plugin.
#>

Set-StrictMode -Version Latest

function Invoke-ContainHelp {
    param(
        [string]$RepoRoot,
        [hashtable]$Config,
        [string[]]$CommandArgs = @()
    )

    $version = $Config.Version

    Write-Output "contain $version (Windows native)"
    Write-Output ''
    Write-Output 'Usage:'
    Write-Output '  pwsh -File bin/contain.ps1 <command> [args]'
    Write-Output ''
    Write-Output 'Core commands:'
    Write-Output '  help                  Show this help message'
    Write-Output '  version               Print version'
    Write-Output '  plugins               List registered commands and plugins'
    Write-Output '  check                 Verify Windows runtime readiness'
    Write-Output '  init                  Configure persistent shell or PATH access'
    Write-Output '  setup wsl <os>        Create a named WSL instance from catalog or image'
    Write-Output '  examples              Show cumulative command/topology example sets'
    Write-Output ''
    Write-Output 'Workload commands:'
    Write-Output '  list                  List workloads for active backend'
    Write-Output '  status  <target>      Show status for a workload'
    Write-Output '  start   <target>      Start a workload'
    Write-Output '  stop    <target>      Stop a workload'
    Write-Output '  enter   <target>      Open an interactive shell into a workload'
    Write-Output '  snap    <target> [name]  Create a snapshot/export of a workload'
    Write-Output ''
    Write-Output 'Observability commands:'
    Write-Output '  events  [group] [limit]  Display event stream  (default: operations, 20)'
    Write-Output '  timing  [group] [limit]  Display timing stream (default: operation, 20)'
    Write-Output ''
    Write-Output 'Backends:'
    Write-Output '  wsl       Windows Subsystem for Linux (stage 1: fully wired)'
    Write-Output '  docker    Docker Desktop or compatible CLI (stage 1: detection only)'
    Write-Output '  hyperv    Hyper-V VMs (stage 1: detection only)'
    Write-Output '  auto      Selects best available backend (default)'
    Write-Output ''
    Write-Output 'Environment overrides:'
    Write-Output '  CONTAIN_WINDOWS_MECH     auto | wsl | docker | hyperv'
    Write-Output '  CONTAIN_DEFAULT_BACKEND  backend alias'
    Write-Output '  CONTAIN_LOG_LEVEL        trace | debug | info | warn | error'
    Write-Output ''
    Write-Output 'Config:'
    Write-Output "  Default: config/defaults/contain.windows.psd1"
    Write-Output "  Local:   config/local/contain.windows.local.psd1  (gitignored)"

    return 0
}

Register-Command -Command 'help' -PluginName 'help' -Handler 'Invoke-ContainHelp' `
    -Path 'lib-win/Contain.Plugins/Help.psm1' -ParallelSafe $true -MutatesState $false `
    -Description 'Print version, usage, built-ins, and commands'

Register-Plugin -PluginName 'help' -PluginType 'command' -Commands @('help') `
    -Path 'lib-win/Contain.Plugins/Help.psm1' -Handler 'Invoke-ContainHelp' `
    -ParallelSafe $true -MutatesState $false -Description 'Help command plugin'

Export-ModuleMember -Function Invoke-ContainHelp
