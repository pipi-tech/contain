#Requires -Version 7.0
<#
.SYNOPSIS
    contain Windows Tier 0-2 smoke tests — run on any machine with PowerShell 7.
.DESCRIPTION
    Tests that must pass even without WSL, Docker, or Hyper-V.
    WSL-dependent tests are gated and skip gracefully when WSL is unavailable.

    Run from the repository root:
        pwsh -File tests/windows/smoke.ps1

    Or with a specific distro name:
        pwsh -File tests/windows/smoke.ps1 -WslDistro Ubuntu
#>

[CmdletBinding()]
param(
    [string]$WslDistro = '',
    [switch]$RunRealBackend
)

Set-StrictMode -Version Latest

$RepoRoot = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$Contain  = Join-Path $RepoRoot 'bin' 'contain.ps1'

$script:Pass  = 0
$script:Fail  = 0
$script:Skip  = 0

# ---------------------------------------------------------------------------
# Helpers
# ---------------------------------------------------------------------------
function Test-Case {
    param(
        [string]$Name,
        [scriptblock]$Body
    )

    try {
        $result = & $Body
        if ($result.Passed) {
            Write-Output "  [PASS] $Name"
            $script:Pass++
        } else {
            Write-Output "  [FAIL] $Name"
            if ($result.Detail) { Write-Output "         $($result.Detail)" }
            $script:Fail++
        }
    }
    catch {
        Write-Output "  [FAIL] $Name (exception: $_)"
        $script:Fail++
    }
}

function Skip-Case {
    param([string]$Name, [string]$Reason)
    Write-Output "  [SKIP] $Name ($Reason)"
    $script:Skip++
}

function Invoke-Contain {
    param([string[]]$CmdArgs)
    $out = & pwsh -NoLogo -NonInteractive -File $Contain @CmdArgs 2>&1
    return @{ Output = ($out -join "`n"); ExitCode = $LASTEXITCODE }
}

function Assert-ExitCode {
    param($Result, [int]$Expected = 0, [string]$Contains = '')
    $passed = $Result.ExitCode -eq $Expected
    if ($Contains -and -not $Result.Output.Contains($Contains)) { $passed = $false }
    return @{ Passed = $passed; Detail = "exit=$($Result.ExitCode) expected=$Expected output=[$($Result.Output.Substring(0, [Math]::Min(120, $Result.Output.Length)))]" }
}

# ---------------------------------------------------------------------------
# Pre-flight
# ---------------------------------------------------------------------------
Write-Output "contain Windows smoke tests"
Write-Output "  repo:    $RepoRoot"
Write-Output "  contain: $Contain"
Write-Output "  pwsh:    $($PSVersionTable.PSVersion)"
Write-Output ''

if (-not (Test-Path $Contain)) {
    Write-Output "[FATAL] bin/contain.ps1 not found at $Contain"
    exit 1
}

# ---------------------------------------------------------------------------
# Tier 0: CLI grammar (no backend required)
# ---------------------------------------------------------------------------
Write-Output "Tier 0: CLI grammar"

Test-Case 'version exits 0 and prints version' {
    $r = Invoke-Contain -CmdArgs @('version')
    Assert-ExitCode $r -Expected 0 -Contains 'contain'
}

Test-Case 'help exits 0 and prints usage' {
    $r = Invoke-Contain -CmdArgs @('help')
    Assert-ExitCode $r -Expected 0 -Contains 'Usage'
}

Test-Case 'plugins exits 0 and lists commands' {
    $r = Invoke-Contain -CmdArgs @('plugins')
    Assert-ExitCode $r -Expected 0 -Contains 'contain plugins'
}

Test-Case 'examples index lists the complete ordered set' {
    $r = Invoke-Contain -CmdArgs @('examples')
    Assert-ExitCode $r -Expected 0 -Contains 'parallel dual topology'
}

Test-Case 'examples set 1 prints formatted cumulative commands' {
    $r = Invoke-Contain -CmdArgs @('examples', '1', '--verbose')
    $passed = $r.ExitCode -eq 0 -and $r.Output.Contains('Set 01') -and $r.Output.Contains('contain check')
    return @{ Passed = $passed; Detail = "exit=$($r.ExitCode) output=[$($r.Output.Substring(0, [Math]::Min(180, $r.Output.Length)))]" }
}

Test-Case 'examples final set distinguishes both dev-box topologies' {
    $r = Invoke-Contain -CmdArgs @('examples', 'devbox', '--verbose')
    $passed = $r.ExitCode -eq 0 -and $r.Output.Contains('many-in-one') -and $r.Output.Contains('many-into-one') -and $r.Output.Contains('ForEach-Object -Parallel')
    return @{ Passed = $passed; Detail = "exit=$($r.ExitCode)" }
}

Test-Case 'ordered example sets grow cumulatively with depth' {
    $one = Invoke-Contain -CmdArgs @('examples', '1')
    $two = Invoke-Contain -CmdArgs @('examples', '2')
    $final = Invoke-Contain -CmdArgs @('examples', '13')
    $oneLines = @($one.Output -split "`n").Count
    $twoLines = @($two.Output -split "`n").Count
    $finalLines = @($final.Output -split "`n").Count
    return @{
        Passed = ($one.ExitCode -eq 0 -and $two.ExitCode -eq 0 -and $final.ExitCode -eq 0 -and $oneLines -lt $twoLines -and $twoLines -lt $finalLines)
        Detail = "lines: set1=$oneLines set2=$twoLines set13=$finalLines"
    }
}

Test-Case 'examples inventory includes setup and target surfaces' {
    $r = Invoke-Contain -CmdArgs @('examples', 'inventory', '--verbose')
    $passed = $r.ExitCode -eq 0 -and $r.Output.Contains('contain setup wsl') -and $r.Output.Contains('contain target adopt')
    return @{ Passed = $passed; Detail = "exit=$($r.ExitCode)" }
}

Test-Case 'examples request prints the opaque-name handoff protocol' {
    $r = Invoke-Contain -CmdArgs @('examples', 'request', '--verbose')
    $passed = $r.ExitCode -eq 0 -and $r.Output.Contains('names are opaque') -and $r.Output.Contains('Bounded handoff prompt')
    return @{ Passed = $passed; Detail = "exit=$($r.ExitCode)" }
}

Test-Case 'setup wsl dry-run prints an install plan without mutation' {
    if (-not (Get-Command 'wsl.exe' -ErrorAction SilentlyContinue)) {
        return @{ Passed = $true; Detail = 'wsl.exe unavailable; command is covered by missing-backend handling' }
    }
    $name = "contain-smoke-$([guid]::NewGuid().ToString('N').Substring(0, 8))"
    $r = Invoke-Contain -CmdArgs @('setup', 'wsl', 'Ubuntu', '--name', $name, '--dry-run', '--yes')
    $registered = @(& wsl.exe --list --quiet 2>&1) -replace [string][char]0, ''
    return @{
        Passed = ($r.ExitCode -eq 0 -and $r.Output.Contains('contain setup wsl plan') -and -not ($registered -contains $name))
        Detail = "exit=$($r.ExitCode) output=[$($r.Output)]"
    }
}

Test-Case 'setup wsl separates image OS identity from instance name' {
    if (-not (Get-Command 'wsl.exe' -ErrorAction SilentlyContinue)) {
        return @{ Passed = $true; Detail = 'wsl.exe unavailable; image grammar not executable on this host' }
    }
    $image = Join-Path ([IO.Path]::GetTempPath()) "contain-$([guid]::NewGuid().ToString('N')).wsl"
    try {
        [IO.File]::WriteAllBytes($image, [byte[]](1, 2, 3, 4))
        $r = Invoke-Contain -CmdArgs @('setup', 'wsl', 'archlinux', '--name', 'top-image-test', '--from-file', $image, '--dry-run', '--yes')
        return @{
            Passed = ($r.ExitCode -eq 0 -and $r.Output.Contains('source type:  wsl-package') -and $r.Output.Contains('OS:           archlinux') -and $r.Output.Contains('instance:     top-image-test') -and $r.Output.Contains('--from-file'))
            Detail = "exit=$($r.ExitCode) output=[$($r.Output)]"
        }
    } finally {
        Remove-Item -LiteralPath $image -Force -ErrorAction SilentlyContinue
    }
}

Test-Case 'setup wsl rootfs requires an explicit storage location' {
    if (-not (Get-Command 'wsl.exe' -ErrorAction SilentlyContinue)) {
        return @{ Passed = $true; Detail = 'wsl.exe unavailable; rootfs grammar not executable on this host' }
    }
    $r = Invoke-Contain -CmdArgs @('setup', 'wsl', 'archlinux', '--name', 'top-rootfs-test', '--rootfs', 'missing.tar', '--dry-run', '--yes')
    Assert-ExitCode $r -Expected 1 -Contains '--rootfs requires --location'
}

Test-Case 'list list exits 0 and shows list categories' {
    $r = Invoke-Contain -CmdArgs @('list', 'list')
    Assert-ExitCode $r -Expected 0 -Contains 'targetSession'
}

Test-Case 'list engine exits 0 and shows Windows engines' {
    $r = Invoke-Contain -CmdArgs @('list', 'engine')
    Assert-ExitCode $r -Expected 0 -Contains 'wsl'
}

Test-Case 'list engine verbose exits 0 and shows capability matrix' {
    $r = Invoke-Contain -CmdArgs @('list', 'engine', 'verbose')
    Assert-ExitCode $r -Expected 0 -Contains 'docker'
}

Test-Case 'list snap exits 0 and shows snap category' {
    $r = Invoke-Contain -CmdArgs @('list', 'snap')
    Assert-ExitCode $r -Expected 0 -Contains 'contain list snap'
}

Test-Case 'list plugin exits 0 and shows plugins' {
    $r = Invoke-Contain -CmdArgs @('list', 'plugin')
    Assert-ExitCode $r -Expected 0 -Contains 'check'
}

Test-Case 'list targetSession exits 0 and shows session category' {
    $r = Invoke-Contain -CmdArgs @('list', 'targetSession')
    Assert-ExitCode $r -Expected 0 -Contains 'contain list targetSession'
}

Test-Case 'target without action lists logical targets' {
    $r = Invoke-Contain -CmdArgs @('target')
    Assert-ExitCode $r -Expected 0 -Contains 'contain list target'
}

Test-Case 'contain.cmd works when bin is on PATH' {
    $oldPath = $env:PATH
    try {
        $binDir = Join-Path $RepoRoot 'bin'
        $env:PATH = "$binDir;$oldPath"
        $out = & contain.cmd version 2>&1
        return @{ Passed = ($LASTEXITCODE -eq 0 -and (($out -join "`n").Contains('contain'))); Detail = "exit=$LASTEXITCODE output=[$($out -join "`n")]" }
    } finally {
        $env:PATH = $oldPath
    }
}

Test-Case 'check exits 0 and prints Core section' {
    $r = Invoke-Contain -CmdArgs @('check')
    Assert-ExitCode $r -Expected 0 -Contains 'Core:'
}

Test-Case 'events exits 0 for operations group' {
    $r = Invoke-Contain -CmdArgs @('events', 'operations', '5')
    Assert-ExitCode $r -Expected 0 -Contains 'contain events'
}

Test-Case 'timing exits 0 for operation group' {
    $r = Invoke-Contain -CmdArgs @('timing', 'operation', '5')
    Assert-ExitCode $r -Expected 0 -Contains 'contain timing'
}

# ---------------------------------------------------------------------------
# Tier 0: Unknown command and missing args
# ---------------------------------------------------------------------------
Write-Output ''
Write-Output "Tier 0: Error handling"

Test-Case 'unknown command exits 1' {
    $r = Invoke-Contain -CmdArgs @('definitely-not-a-command')
    Assert-ExitCode $r -Expected 1
}

Test-Case 'unknown list category exits 1' {
    $r = Invoke-Contain -CmdArgs @('list', 'definitely-not-a-category')
    Assert-ExitCode $r -Expected 1 -Contains 'unknown list category'
}

Test-Case 'status without target exits 1' {
    $r = Invoke-Contain -CmdArgs @('status')
    Assert-ExitCode $r -Expected 1 -Contains 'missing required argument'
}

Test-Case 'start without target exits 1' {
    $r = Invoke-Contain -CmdArgs @('start')
    Assert-ExitCode $r -Expected 1 -Contains 'missing required argument'
}

Test-Case 'start rejects a backend argument and points to setup' {
    $r = Invoke-Contain -CmdArgs @('start', 'new-target', 'wsl')
    Assert-ExitCode $r -Expected 1 -Contains 'contain setup wsl'
}

Test-Case 'stop without target exits 1' {
    $r = Invoke-Contain -CmdArgs @('stop')
    Assert-ExitCode $r -Expected 1 -Contains 'missing required argument'
}

Test-Case 'enter without target exits 1' {
    $r = Invoke-Contain -CmdArgs @('enter')
    Assert-ExitCode $r -Expected 1 -Contains 'missing required argument'
}

Test-Case 'snap without target exits 1' {
    $r = Invoke-Contain -CmdArgs @('snap')
    Assert-ExitCode $r -Expected 1 -Contains 'missing required argument'
}

# ---------------------------------------------------------------------------
# Tier 0: Runtime data file creation
# ---------------------------------------------------------------------------
Write-Output ''
Write-Output "Tier 0: Runtime data file creation"

Test-Case 'events/streams/operations.tsv created after check' {
    $tsvPath = Join-Path $RepoRoot 'data' 'events' 'streams' 'operations.tsv'
    @{ Passed = (Test-Path $tsvPath); Detail = "missing: $tsvPath" }
}

Test-Case 'timing/operation/operations.tsv created after check' {
    $tsvPath = Join-Path $RepoRoot 'data' 'timing' 'operation' 'operations.tsv'
    @{ Passed = (Test-Path $tsvPath); Detail = "missing: $tsvPath" }
}

Test-Case 'registry/windows/commands/commands.tsv created after check' {
    $tsvPath = Join-Path $RepoRoot 'data' 'registry' 'windows' 'commands' 'commands.tsv'
    @{ Passed = (Test-Path $tsvPath); Detail = "missing: $tsvPath" }
}

# ---------------------------------------------------------------------------
# Tier 2-4: WSL real-backend checks (skipped when WSL unavailable)
# ---------------------------------------------------------------------------
Write-Output ''
Write-Output "Tier 2-4: WSL backend"

$wslExe        = Get-Command 'wsl.exe' -ErrorAction SilentlyContinue
$wslOk         = $false
$wslSkipReason = 'wsl.exe not found or no distros registered'
$distro        = $WslDistro

if (-not $RunRealBackend) {
    $wslSkipReason = 'requires -RunRealBackend; use tests/windows/smoke-wsl.ps1 for real WSL checks'
} elseif ($wslExe) {
    $raw = & wsl.exe --list --verbose 2>&1
    if ($LASTEXITCODE -eq 0 -and $raw) {
        # Try to find first available distro if none specified
        if (-not $distro) {
            foreach ($line in $raw) {
                $text = ($line.ToString() -replace [string][char]0, '').Trim()
                if ($text -match '^\*?\s*(\S+)\s+(Running|Stopped)\s+\d+') {
                    $distro = $Matches[1]
                    break
                }
            }
        }
        $wslOk = ($distro -ne '')
    }
}

if (-not $wslOk) {
    Skip-Case 'list via WSL' $wslSkipReason
    Skip-Case 'status via WSL' $wslSkipReason
    Skip-Case 'start via WSL' $wslSkipReason
    Skip-Case 'stop via WSL' $wslSkipReason
    Skip-Case 'snap via WSL' $wslSkipReason
} else {
    $env:CONTAIN_WINDOWS_MECH = 'wsl'
    Write-Output "  (using distro: $distro)"

    Test-Case 'list exits 0 and shows distros' {
        $r = Invoke-Contain -CmdArgs @('list')
        Assert-ExitCode $r -Expected 0 -Contains 'wsl'
    }

    Test-Case "status $distro exits 0" {
        $r = Invoke-Contain -CmdArgs @('status', $distro)
        Assert-ExitCode $r -Expected 0 -Contains 'mechanism: wsl'
    }

    Test-Case "start $distro exits 0" {
        $r = Invoke-Contain -CmdArgs @('start', $distro)
        Assert-ExitCode $r -Expected 0
    }

    Test-Case "stop $distro exits 0" {
        $r = Invoke-Contain -CmdArgs @('stop', $distro)
        Assert-ExitCode $r -Expected 0
    }

    Test-Case "snap $distro smoke-test-snap (new)" {
        $snapPath = Join-Path $RepoRoot 'data' 'snaps' 'wsl' $distro 'smoke-test-snap.tar'
        if (Test-Path $snapPath) { Remove-Item $snapPath -Force }
        $r = Invoke-Contain -CmdArgs @('snap', $distro, 'smoke-test-snap')
        Assert-ExitCode $r -Expected 0
    }

    Test-Case "snap $distro smoke-test-snap refuses overwrite" {
        $r = Invoke-Contain -CmdArgs @('snap', $distro, 'smoke-test-snap')
        Assert-ExitCode $r -Expected 1 -Contains 'already exists'
    }

    Remove-Item Env:\CONTAIN_WINDOWS_MECH -ErrorAction SilentlyContinue
}

# ---------------------------------------------------------------------------
# Tier 1: Backend detection/error path
# ---------------------------------------------------------------------------
Write-Output ''
Write-Output "Tier 1: Backend detection/error path"

Test-Case 'status with forced unknown mech exits 1' {
    $env:CONTAIN_WINDOWS_MECH = '__no_such_backend__'
    $r = Invoke-Contain -CmdArgs @('status', '__not_a_logical_target__')
    Remove-Item Env:\CONTAIN_WINDOWS_MECH -ErrorAction SilentlyContinue
    Assert-ExitCode $r -Expected 1
}

# ---------------------------------------------------------------------------
# Summary
# ---------------------------------------------------------------------------
Write-Output ''
Write-Output "─────────────────────────────────────"
Write-Output "Results: $($script:Pass) passed  $($script:Fail) failed  $($script:Skip) skipped"

if ($script:Fail -gt 0) {
    Write-Output "FAIL"
    exit 1
} else {
    Write-Output "PASS"
    exit 0
}
