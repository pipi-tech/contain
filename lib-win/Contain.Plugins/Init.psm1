<#
.SYNOPSIS
    contain init command plugin.
#>

Set-StrictMode -Version Latest

function Invoke-ContainInit {
    param(
        [string]$RepoRoot,
        [hashtable]$Config,
        [string[]]$CommandArgs = @()
    )

    $argsList = @($CommandArgs)
    if ($argsList.Count -gt 0 -and $argsList[0] -eq 'target') {
        if ($argsList.Count -lt 2) {
            Write-Output 'Usage: contain init target <name> [options]'
            return 1
        }
        return Invoke-ContainTarget -RepoRoot $RepoRoot -Config $Config `
            -CommandArgs (@('create', $argsList[1]) + @($argsList | Select-Object -Skip 2))
    }

    $setupScript = Join-Path $RepoRoot 'windows' 'install.ps1'
    if (-not (Test-Path -LiteralPath $setupScript)) {
        Write-Output "contain init: setup helper not found: $setupScript"
        return 1
    }

    $mode = 'Prompt'
    $yes = $false
    $dryRun = $false
    for ($i = 0; $i -lt $argsList.Count; $i++) {
        $arg = $argsList[$i]
        switch -Regex ($arg) {
            '^--mode$' {
                if (($i + 1) -ge $argsList.Count) {
                    Write-Output 'contain init: --mode requires shell or path'
                    return 1
                }
                $i++
                $mode = $argsList[$i]
                continue
            }
            '^--mode=(.+)$' { $mode = $Matches[1]; continue }
            '^(--yes|-y)$' { $yes = $true; continue }
            '^--dry-run$' { $dryRun = $true; continue }
            '^(--help|-h)$' {
                Write-Output 'Usage: contain init [--mode shell|path] [--yes] [--dry-run]'
                Write-Output ''
                Write-Output '  shell  Add the lazy loader to the PowerShell profile.'
                Write-Output '  path   Add the contain bin directory to the user PATH.'
                return 0
            }
            default {
                Write-Output "contain init: unknown argument: $arg"
                return 1
            }
        }
    }

    if ($mode -notin @('Prompt', 'Shell', 'Path', 'prompt', 'shell', 'path')) {
        Write-Output "contain init: invalid mode '$mode' (expected shell or path)"
        return 1
    }

    $invokeArgs = @('-NoLogo', '-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', $setupScript, '-Mode', $mode)
    if ($yes) { $invokeArgs += '-Yes' }
    if ($dryRun) { $invokeArgs += '-DryRun' }

    & pwsh @invokeArgs
    return $LASTEXITCODE
}

Register-Command -Command 'init' -PluginName 'init' -Handler 'Invoke-ContainInit' `
    -Path 'lib-win/Contain.Plugins/Init.psm1' -ParallelSafe $false -MutatesState $true `
    -Description 'Verify contain and configure consented shell or PATH access'

Register-Plugin -PluginName 'init' -PluginType 'command' -Commands @('init') `
    -Path 'lib-win/Contain.Plugins/Init.psm1' -Handler 'Invoke-ContainInit' `
    -ParallelSafe $false -MutatesState $true `
    -Description 'Init and setup command plugin'

Export-ModuleMember -Function Invoke-ContainInit
