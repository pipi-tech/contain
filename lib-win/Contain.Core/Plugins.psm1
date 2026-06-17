<#
.SYNOPSIS
    Contain.Core.Plugins - plugin loader and command dispatcher.
#>

Set-StrictMode -Version Latest

$script:ContainLastExitCode = 0

function Register-ContainPlugins {
    param([string]$RepoRoot)

    $pluginsDir = Join-Path $RepoRoot 'lib-win' 'Contain.Plugins'
    if (-not (Test-Path $pluginsDir)) {
        Write-Warning "contain: plugins directory not found: $pluginsDir"
        return
    }

    Initialize-AllEventStreams -RepoRoot $RepoRoot
    Initialize-AllTimingFiles  -RepoRoot $RepoRoot

    $psm1Files = Get-ChildItem -Path $pluginsDir -Filter '*.psm1' | Sort-Object Name
    foreach ($f in $psm1Files) {
        Import-Module $f.FullName -Force -DisableNameChecking -Global
    }

    Save-Registry -RepoRoot $RepoRoot
}

function Invoke-ContainCommand {
    param(
        [string]$Command,
        [string[]]$CommandArgs = @()
    )

    $repoRoot = Get-ContainRepoRoot
    $cfg      = Get-ContainConfig

    $script:ContainLastExitCode = 0
    $global:CONTAIN_LAST_EXIT_CODE = 0

    $t = Start-ContainTiming -Command $Command -Phase 'dispatch' -Mode 'windows' -Source 'contain.ps1'

    try {
        Dispatch-Command -Command $Command -CommandArgs $CommandArgs -RepoRoot $repoRoot -Config $cfg

        $exitCode = [int]$script:ContainLastExitCode
        $global:CONTAIN_LAST_EXIT_CODE = $exitCode

        Write-ContainEvent -RepoRoot $repoRoot -Stream 'operations' `
            -Event 'command' -Command $Command -Status 'ok' -Detail "exit=$exitCode"

        Stop-ContainTiming -RepoRoot $repoRoot -Context $t -Group 'operation'
    }
    catch {
        $script:ContainLastExitCode = 1
        $global:CONTAIN_LAST_EXIT_CODE = 1

        Write-ContainEvent -RepoRoot $repoRoot -Stream 'errors' `
            -Event 'command' -Command $Command -Status 'error' -Detail "$_"

        Stop-ContainTiming -RepoRoot $repoRoot -Context $t -Group 'operation' -Detail "error=$_"

        Write-Error "contain: $_"
    }
}

function Dispatch-Command {
    param(
        [string]$Command,
        [string[]]$CommandArgs,
        [string]$RepoRoot,
        [hashtable]$Config
    )

    $reg = Get-RegisteredCommand -Command $Command

    if (-not $reg) {
        Write-Output "contain: unknown command '$Command'"
        Write-Output "Run 'contain help' for usage."
        $script:ContainLastExitCode = 1
        return
    }

    $handlerFn = $reg.Handler

    if (-not (Get-Command $handlerFn -ErrorAction SilentlyContinue)) {
        Write-Output "contain: handler '$handlerFn' not found for command '$Command'"
        $script:ContainLastExitCode = 1
        return
    }

    $result = @(& $handlerFn -RepoRoot $RepoRoot -Config $Config -CommandArgs $CommandArgs)

    if ($result.Count -eq 0) {
        $script:ContainLastExitCode = 0
        return
    }

    $last = $result[$result.Count - 1]
    $hasExplicitExitCode = $last -is [int] -or $last -is [long] -or $last -is [short] -or $last -is [byte]

    if ($hasExplicitExitCode) {
        $script:ContainLastExitCode = [int]$last

        if ($result.Count -gt 1) {
            for ($i = 0; $i -lt ($result.Count - 1); $i++) {
                Write-Output $result[$i]
            }
        }

        return
    }

    foreach ($item in $result) {
        Write-Output $item
    }

    $script:ContainLastExitCode = 0
}

Export-ModuleMember -Function Register-ContainPlugins, Invoke-ContainCommand
