#Requires -Version 7.0
<#
.SYNOPSIS
    contain Windows Pester test suite.
.DESCRIPTION
    Structured tests using Pester v5. If Pester is not installed, the test file
    prints instructions and exits. To install: Install-Module Pester -Force

    Run from repo root:
        Invoke-Pester tests/windows/contain.tests.ps1 -Output Detailed

    Or directly:
        pwsh -File tests/windows/contain.tests.ps1
#>

# ── Auto-run via pwsh -File (no Pester dependency for basic execution) ────
if ($MyInvocation.InvocationName -eq $PSCommandPath -or
    $PSCommandPath -match 'contain\.tests\.ps1$') {
    $pester = Get-Module -ListAvailable -Name Pester -ErrorAction SilentlyContinue |
              Where-Object { $_.Version.Major -ge 5 } |
              Select-Object -First 1
    if (-not $pester) {
        Write-Output "Pester 5+ not installed."
        Write-Output "Install with: Install-Module Pester -Force"
        Write-Output ""
        Write-Output "Falling back to smoke.ps1..."
        $smokeScript = Join-Path $PSScriptRoot 'smoke.ps1'
        & pwsh -File $smokeScript @args
        exit $LASTEXITCODE
    }

    Import-Module Pester -MinimumVersion 5.0 -Force
    $cfg = [PesterConfiguration]::Default
    $cfg.Run.Path       = $PSCommandPath
    $cfg.Output.Verbosity = 'Detailed'
    Invoke-Pester -Configuration $cfg
    exit $LASTEXITCODE
}

# ── Pester test definitions ─────────────────────────────────────────────
BeforeAll {
    $RepoRoot = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
    $Contain  = Join-Path $RepoRoot 'bin' 'contain.ps1'

    function Invoke-Contain {
        param([string[]]$CmdArgs)
        $out = & pwsh -NoLogo -NonInteractive -File $Contain @CmdArgs 2>&1
        return @{ Output = ($out -join "`n"); ExitCode = $LASTEXITCODE }
    }
}

Describe 'Core commands' {
    It 'version exits 0' {
        $r = Invoke-Contain @('version')
        $r.ExitCode | Should -Be 0
        $r.Output   | Should -Match 'contain'
    }

    It 'help exits 0 and contains Usage' {
        $r = Invoke-Contain @('help')
        $r.ExitCode | Should -Be 0
        $r.Output   | Should -Match 'Usage'
    }

    It 'plugins exits 0' {
        $r = Invoke-Contain @('plugins')
        $r.ExitCode | Should -Be 0
        $r.Output   | Should -Match 'contain plugins'
    }

    It 'check exits 0 and shows Core section' {
        $r = Invoke-Contain @('check')
        $r.ExitCode | Should -Be 0
        $r.Output   | Should -Match 'Core:'
    }

    It 'events exits 0' {
        $r = Invoke-Contain @('events', 'operations', '5')
        $r.ExitCode | Should -Be 0
        $r.Output   | Should -Match 'contain events'
    }

    It 'timing exits 0' {
        $r = Invoke-Contain @('timing', 'operation', '5')
        $r.ExitCode | Should -Be 0
        $r.Output   | Should -Match 'contain timing'
    }
}

Describe 'Error handling' {
    It 'unknown command exits 1' {
        $r = Invoke-Contain @('definitely-not-a-command')
        $r.ExitCode | Should -Be 1
    }

    It 'status without target exits 1' {
        $r = Invoke-Contain @('status')
        $r.ExitCode | Should -Be 1
        $r.Output   | Should -Match 'missing required argument'
    }

    It 'start without target exits 1' {
        $r = Invoke-Contain @('start')
        $r.ExitCode | Should -Be 1
    }

    It 'stop without target exits 1' {
        $r = Invoke-Contain @('stop')
        $r.ExitCode | Should -Be 1
    }

    It 'enter without target exits 1' {
        $r = Invoke-Contain @('enter')
        $r.ExitCode | Should -Be 1
    }

    It 'snap without target exits 1' {
        $r = Invoke-Contain @('snap')
        $r.ExitCode | Should -Be 1
    }
}

Describe 'Data file creation' {
    BeforeAll {
        $RepoRoot2 = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
    }

    It 'operations.tsv exists after check' {
        $p = Join-Path $RepoRoot2 'data' 'events' 'streams' 'operations.tsv'
        $p | Should -Exist
    }

    It 'timing operations.tsv exists after check' {
        $p = Join-Path $RepoRoot2 'data' 'timing' 'operation' 'operations.tsv'
        $p | Should -Exist
    }

    It 'commands.tsv exists after check' {
        $p = Join-Path $RepoRoot2 'data' 'registry' 'windows' 'commands' 'commands.tsv'
        $p | Should -Exist
    }
}

Describe 'WSL backend' -Skip:((-not (Get-Command 'wsl.exe' -ErrorAction SilentlyContinue))) {
    BeforeAll {
        $env:CONTAIN_WINDOWS_MECH = 'wsl'
        $raw = & wsl.exe --list --verbose 2>&1
        $script:WslDistro = ''
        foreach ($line in $raw) {
            if ($line -match '^\*?\s*(\S+)\s+(Running|Stopped)\s+\d+') {
                $script:WslDistro = $Matches[1]; break
            }
        }
    }

    AfterAll {
        Remove-Item Env:\CONTAIN_WINDOWS_MECH -ErrorAction SilentlyContinue
    }

    It 'list exits 0' -Skip:($script:WslDistro -eq '') {
        $r = Invoke-Contain @('list')
        $r.ExitCode | Should -Be 0
    }

    It 'status exits 0' -Skip:($script:WslDistro -eq '') {
        $r = Invoke-Contain @('status', $script:WslDistro)
        $r.ExitCode | Should -Be 0
    }

    It 'start exits 0' -Skip:($script:WslDistro -eq '') {
        $r = Invoke-Contain @('start', $script:WslDistro)
        $r.ExitCode | Should -Be 0
    }

    It 'stop exits 0' -Skip:($script:WslDistro -eq '') {
        $r = Invoke-Contain @('stop', $script:WslDistro)
        $r.ExitCode | Should -Be 0
    }
}
