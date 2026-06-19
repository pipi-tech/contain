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
        Dispatch-ObjectCommand -Target $Command -ObjectArgs $CommandArgs -RepoRoot $RepoRoot -Config $Config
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

function Dispatch-ObjectCommand {
    param(
        [string]$Target,
        [string[]]$ObjectArgs = @(),
        [string]$RepoRoot,
        [hashtable]$Config
    )

    if (-not $Target) {
        Write-Output "contain: missing command or target"
        Write-Output "Run 'contain help' for usage."
        $script:ContainLastExitCode = 1
        return
    }

    $objectArgsList = @()
    if ($null -ne $ObjectArgs) {
        $objectArgsList = @($ObjectArgs)
    }

    $action = if ($objectArgsList.Count -ge 1 -and $objectArgsList[0]) { $objectArgsList[0] } else { '' }
    $rest = if ($objectArgsList.Count -gt 1) { @($objectArgsList[1..($objectArgsList.Count - 1)]) } else { @() }

    switch ($action) {
        ''       { Dispatch-DefaultObjectAction -Target $Target -RepoRoot $RepoRoot -Config $Config; return }
        'enter'  { Dispatch-Command -Command 'enter'  -CommandArgs (@($Target) + $rest) -RepoRoot $RepoRoot -Config $Config; return }
        'status' { Dispatch-Command -Command 'status' -CommandArgs (@($Target) + $rest) -RepoRoot $RepoRoot -Config $Config; return }
        'start'  { Dispatch-Command -Command 'start'  -CommandArgs (@($Target) + $rest) -RepoRoot $RepoRoot -Config $Config; return }
        'stop'   { Dispatch-Command -Command 'stop'   -CommandArgs (@($Target) + $rest) -RepoRoot $RepoRoot -Config $Config; return }
        'snap'   { Dispatch-Command -Command 'snap'   -CommandArgs (@($Target) + $rest) -RepoRoot $RepoRoot -Config $Config; return }
        'init'   { Dispatch-Command -Command 'target' -CommandArgs (@('create', $Target) + $rest) -RepoRoot $RepoRoot -Config $Config; return }
        'check'  { Dispatch-Command -Command 'target' -CommandArgs @('check', $Target) -RepoRoot $RepoRoot -Config $Config; return }
        'quarantine' { Dispatch-Command -Command 'target' -CommandArgs (@('quarantine', $Target) + $rest) -RepoRoot $RepoRoot -Config $Config; return }
        'release' { Dispatch-Command -Command 'target' -CommandArgs (@('release', $Target) + $rest) -RepoRoot $RepoRoot -Config $Config; return }
        'detach' { Dispatch-Command -Command 'target' -CommandArgs (@('detach', $Target) + $rest) -RepoRoot $RepoRoot -Config $Config; return }
        'retire' { Dispatch-Command -Command 'target' -CommandArgs (@('retire', $Target) + $rest) -RepoRoot $RepoRoot -Config $Config; return }
        'engine' { Dispatch-ObjectEngineAction -Target $Target -Args $rest; return }
        default {
            Write-Output "contain: unknown action '$action' for target '$Target'"
            Write-Output "Usage: contain <target> [init|status|check|quarantine|release|detach|retire|enter|start|stop|snap|engine]"
            $script:ContainLastExitCode = 1
            return
        }
    }
}

function Dispatch-DefaultObjectAction {
    param(
        [string]$Target,
        [string]$RepoRoot,
        [hashtable]$Config
    )

    $statusResult = Invoke-CommandForObjectDefault -Command 'status' -CommandArgs @($Target) -RepoRoot $RepoRoot -Config $Config
    $statusOutput = $statusResult.Output

    foreach ($line in $statusOutput) {
        Write-Output $line
    }

    if ($statusResult.ExitCode -ne 0) {
        $script:ContainLastExitCode = $statusResult.ExitCode
        return
    }

    $isRunning = (($statusOutput -join "`n") -match '(?im)^\s*state:\s*Running\s*$')
    if (-not $isRunning) {
        $script:ContainLastExitCode = 0
        return
    }

    Dispatch-Command -Command 'enter' -CommandArgs @($Target) -RepoRoot $RepoRoot -Config $Config
}

function Invoke-CommandForObjectDefault {
    param(
        [string]$Command,
        [string[]]$CommandArgs,
        [string]$RepoRoot,
        [hashtable]$Config
    )

    $previousExit = $script:ContainLastExitCode
    $output = @(& {
        Dispatch-Command -Command $Command -CommandArgs $CommandArgs -RepoRoot $RepoRoot -Config $Config
    })
    $exitCode = [int]$script:ContainLastExitCode
    $script:ContainLastExitCode = $previousExit

    return @{
        Output   = $output
        ExitCode = $exitCode
    }
}

function Dispatch-ObjectEngineAction {
    param(
        [string]$Target,
        [string[]]$Args = @()
    )

    $argList = @()
    if ($null -ne $Args) {
        $argList = @($Args)
    }

    $engine = if ($argList.Count -ge 1 -and $argList[0]) { $argList[0] } else { '' }

    if (-not $engine) {
        Write-Output "contain target engine"
        Write-Output ''
        Write-Output "  target: $Target"
        Write-Output "  status: planned"
        Write-Output ''
        Write-Output "Engine assignment will create or select an engine branch in the target/snap tree."
        $script:ContainLastExitCode = 0
        return
    }

    Write-Output "contain target engine"
    Write-Output ''
    Write-Output "  target: $Target"
    Write-Output "  requested engine: $engine"
    Write-Output "  status: planned"
    Write-Output ''
    Write-Output "Engine changes will be implemented through the target/snap tree model, not by mutating default config."
    $script:ContainLastExitCode = 0
}

Export-ModuleMember -Function Register-ContainPlugins, Invoke-ContainCommand
