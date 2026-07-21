#Requires -Version 7.0
<#
.SYNOPSIS
    contain Windows real-backend smoke tests for WSL.
.DESCRIPTION
    Runs Tier 2 read-only checks and a Tier 5 non-interactive enter check
    against a real WSL distro. Lifecycle and artifact tests are gated because
    they mutate distro state or create large export files.

    Run from the repository root:
        pwsh -File tests/windows/smoke-wsl.ps1 -Distro kali-linux

    Optional mutation/artifact tiers:
        pwsh -File tests/windows/smoke-wsl.ps1 -Distro kali-linux -AllowMutation
        pwsh -File tests/windows/smoke-wsl.ps1 -Distro kali-linux -AllowArtifact
#>

[CmdletBinding()]
param(
    [string]$Distro = $env:CONTAIN_TEST_TARGET,
    [switch]$AllowMutation,
    [switch]$AllowArtifact,
    [string]$SnapName = $(if ($env:CONTAIN_TEST_SNAP_NAME) { $env:CONTAIN_TEST_SNAP_NAME } else { 'smoke-test-snap' })
)

Set-StrictMode -Version Latest

$RepoRoot = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$Contain  = Join-Path $RepoRoot 'bin' 'contain.ps1'
$TempRoot = Join-Path ([IO.Path]::GetTempPath()) "contain-wsl-smoke-$([guid]::NewGuid().ToString('N'))"
$LogicalTarget = 'wsl.smoke'

$script:Pass = 0
$script:Fail = 0
$script:Skip = 0

function Test-Case {
    param([string]$Name, [scriptblock]$Body)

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
    } catch {
        Write-Output "  [FAIL] $Name (exception: $($_.Exception.Message))"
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
    $env:CONTAIN_WINDOWS_MECH = 'wsl'
    $out = & pwsh -NoLogo -NonInteractive -File $Contain @CmdArgs 2>&1
    return @{ Output = ($out -join "`n"); ExitCode = $LASTEXITCODE }
}

function Assert-ExitCode {
    param($Result, [int]$Expected = 0, [string]$Contains = '')

    $passed = $Result.ExitCode -eq $Expected
    if ($Contains -and -not $Result.Output.Contains($Contains)) { $passed = $false }
    return @{
        Passed = $passed
        Detail = "exit=$($Result.ExitCode) expected=$Expected output=[$($Result.Output.Substring(0, [Math]::Min(160, $Result.Output.Length)))]"
    }
}

function Get-WslDistroNames {
    $raw = & wsl.exe --list --quiet 2>&1
    if ($LASTEXITCODE -ne 0) { return @() }

    $names = @()
    foreach ($line in $raw) {
        $name = ($line.ToString() -replace [string][char]0, '').Trim()
        if ($name) { $names += $name }
    }
    return $names
}

function Get-WslRunningDistroNames {
    $raw = & wsl.exe --list --running --quiet 2>&1
    if ($LASTEXITCODE -ne 0) { return @() }

    $names = @()
    foreach ($line in $raw) {
        $name = ($line.ToString() -replace [string][char]0, '').Trim()
        if ($name) { $names += $name }
    }
    return $names
}

Write-Output "contain Windows WSL real-backend smoke"
Write-Output "  repo:    $RepoRoot"
Write-Output "  contain: $Contain"
Write-Output ''

if (-not (Get-Command 'wsl.exe' -ErrorAction SilentlyContinue)) {
    Write-Output '[FATAL] wsl.exe not found'
    exit 1
}

$distros = @(Get-WslDistroNames)
if (-not $Distro) {
    $Distro = $distros | Where-Object { $_ -eq 'kali-linux' } | Select-Object -First 1
}
if (-not $Distro) {
    $Distro = $distros | Select-Object -First 1
}

if (-not $Distro) {
    Write-Output '[FATAL] no WSL distros registered'
    exit 1
}

if ($distros -notcontains $Distro) {
    Write-Output "[FATAL] WSL distro '$Distro' not found. Available: $($distros -join ', ')"
    exit 1
}

$runningBefore = @(Get-WslRunningDistroNames) -contains $Distro

$env:CONTAIN_TARGETS_DIR = Join-Path $TempRoot 'targets'
$env:CONTAIN_TARGET_REGISTRY_DIR = Join-Path $TempRoot 'registry'
$env:CONTAIN_TARGET_LOCK_DIR = Join-Path $TempRoot 'locks'
$env:CONTAIN_DISCOVERY_DIR = Join-Path $TempRoot 'discovery'
$env:CONTAIN_SETUP_RECEIPT_DIR = Join-Path $TempRoot 'setup-receipts'
New-Item -ItemType Directory -Path $env:CONTAIN_SETUP_RECEIPT_DIR -Force | Out-Null
$testReceipt = [ordered]@{
    schema = 'contain.setup-receipt.v1'
    engine = 'wsl'
    native_id = $Distro
    os_id = 'smoke-os'
    source_kind = 'catalog'
    source_ref = 'smoke-catalog-id'
    source_digest = $null
}
$testReceiptPath = Join-Path $env:CONTAIN_SETUP_RECEIPT_DIR "$($Distro.ToLowerInvariant()).json"
[IO.File]::WriteAllText($testReceiptPath, (($testReceipt | ConvertTo-Json -Depth 10) + "`n"), [Text.Encoding]::UTF8)

Write-Output "  distro:  $Distro"
Write-Output ''

Write-Output 'Tier 2: Read-only WSL backend'

Test-Case 'approved WSL discovery exits 0 and includes selected distro' {
    $r = Invoke-Contain -CmdArgs @('discover', 'engine', 'wsl', '--yes')
    Assert-ExitCode $r -Expected 0 -Contains $Distro
}

Test-Case "adopt $Distro as logical target $LogicalTarget" {
    $r = Invoke-Contain -CmdArgs @('target', 'adopt', $LogicalTarget, '--engine', 'wsl', '--source', $Distro, '--yes')
    Assert-ExitCode $r -Expected 0 -Contains 'attached_new'
}

Test-Case 'setup provenance survives discovery and immutable adoption' {
    $index = Import-Csv -LiteralPath (Join-Path $env:CONTAIN_TARGET_REGISTRY_DIR 'names.tsv') -Delimiter "`t"
    $row = $index | Where-Object { $_.name -eq $LogicalTarget } | Select-Object -First 1
    if (-not $row) { return @{ Passed = $false; Detail = 'logical target index row missing' } }
    $initPath = Join-Path (Join-Path (Join-Path $env:CONTAIN_TARGETS_DIR $row.target_id) 'trunk') 'init.json'
    $init = Get-Content -Raw -LiteralPath $initPath | ConvertFrom-Json -Depth 30
    $attributes = $init.trunk.source.engine_attributes.wsl
    return @{
        Passed = ($attributes.os_id -eq 'smoke-os' -and $attributes.source_kind -eq 'catalog' -and $attributes.source_ref -eq 'smoke-catalog-id')
        Detail = "attributes=$($attributes | ConvertTo-Json -Compress)"
    }
}

Test-Case "status $Distro exits 0" {
    $r = Invoke-Contain -CmdArgs @('status', $Distro)
    Assert-ExitCode $r -Expected 0 -Contains 'mechanism: wsl'
}

Test-Case "object form $Distro status exits 0" {
    $r = Invoke-Contain -CmdArgs @($Distro, 'status')
    Assert-ExitCode $r -Expected 0 -Contains 'mechanism: wsl'
}

Test-Case "logical target $LogicalTarget status routes to $Distro" {
    $r = Invoke-Contain -CmdArgs @('status', $LogicalTarget)
    $assert = Assert-ExitCode $r -Expected 0 -Contains "native id: $Distro"
    if ($assert.Passed -and -not $r.Output.Contains("Workload: $LogicalTarget")) {
        $assert.Passed = $false
        $assert.Detail = 'logical display name missing from WSL status'
    }
    $assert
}

Test-Case "object form $LogicalTarget status routes to $Distro" {
    $r = Invoke-Contain -CmdArgs @($LogicalTarget, 'status')
    Assert-ExitCode $r -Expected 0 -Contains "native id: $Distro"
}

Write-Output ''
Write-Output 'Tier 5: Non-interactive enter'

Test-Case "enter $Distro uname -s exits 0" {
    $r = Invoke-Contain -CmdArgs @('enter', $Distro, 'uname', '-s')
    Assert-ExitCode $r -Expected 0 -Contains 'Linux'
}

Test-Case "object form $Distro enter uname -s exits 0" {
    $r = Invoke-Contain -CmdArgs @($Distro, 'enter', 'uname', '-s')
    Assert-ExitCode $r -Expected 0 -Contains 'Linux'
}

Test-Case "logical target $LogicalTarget enter uname -s exits 0" {
    $r = Invoke-Contain -CmdArgs @('enter', $LogicalTarget, 'uname', '-s')
    $assert = Assert-ExitCode $r -Expected 0 -Contains 'Linux'
    if ($assert.Passed -and -not $r.Output.Contains("native id: $Distro")) {
        $assert.Passed = $false
        $assert.Detail = 'logical route did not report native WSL id'
    }
    $assert
}

Write-Output ''
Write-Output 'Tier 1: Object grammar metadata'

Test-Case "object form $Distro engine wsl is planned" {
    $r = Invoke-Contain -CmdArgs @($Distro, 'engine', 'wsl')
    Assert-ExitCode $r -Expected 0 -Contains 'status: planned'
}

Write-Output ''
Write-Output 'Tier 3: Lifecycle WSL backend'

if (-not $AllowMutation) {
    Skip-Case "start $Distro" 'requires -AllowMutation'
    Skip-Case "stop $Distro" 'requires -AllowMutation'
} else {
    Test-Case "start $LogicalTarget routes to $Distro" {
        $r = Invoke-Contain -CmdArgs @('start', $LogicalTarget)
        Assert-ExitCode $r -Expected 0 -Contains "native id: $Distro"
    }

    Test-Case "start $LogicalTarget is idempotent" {
        # WSL may stop after its last Windows-side client exits. Delay long
        # enough to prove that contain's start keepalive is durable.
        Start-Sleep -Seconds 10
        $r = Invoke-Contain -CmdArgs @('start', $LogicalTarget)
        Assert-ExitCode $r -Expected 0 -Contains 'status: already running'
    }

    Test-Case "stop $LogicalTarget routes to $Distro" {
        $r = Invoke-Contain -CmdArgs @('stop', $LogicalTarget)
        Assert-ExitCode $r -Expected 0 -Contains "native id: $Distro"
    }

    Test-Case "stop $LogicalTarget is idempotent" {
        $r = Invoke-Contain -CmdArgs @('stop', $LogicalTarget)
        Assert-ExitCode $r -Expected 0 -Contains 'status: already stopped'
    }
}

Write-Output ''
Write-Output 'Tier 4: Artifact WSL backend'

if (-not $AllowArtifact) {
    Skip-Case "snap $Distro $SnapName" 'requires -AllowArtifact'
} else {
    Test-Case "snap $Distro $SnapName refuses overwrite after create" {
        $snapPath = Join-Path $RepoRoot 'data' 'snaps' 'wsl' $Distro "$SnapName.tar"
        if (Test-Path $snapPath) { Remove-Item $snapPath -Force }

        $first = Invoke-Contain -CmdArgs @('snap', $Distro, $SnapName)
        if ($first.ExitCode -ne 0) {
            return @{ Passed = $false; Detail = "first snap failed: $($first.Output)" }
        }

        $second = Invoke-Contain -CmdArgs @('snap', $Distro, $SnapName)
        Assert-ExitCode $second -Expected 1 -Contains 'already exists'
    }
}

Remove-Item Env:\CONTAIN_WINDOWS_MECH -ErrorAction SilentlyContinue

if ($AllowMutation -and $runningBefore) {
    Invoke-Contain -CmdArgs @('start', $Distro) | Out-Null
}

foreach ($name in @('CONTAIN_TARGETS_DIR', 'CONTAIN_TARGET_REGISTRY_DIR', 'CONTAIN_TARGET_LOCK_DIR', 'CONTAIN_DISCOVERY_DIR', 'CONTAIN_SETUP_RECEIPT_DIR')) {
    Remove-Item "Env:$name" -ErrorAction SilentlyContinue
}
Remove-Item -LiteralPath $TempRoot -Recurse -Force -ErrorAction SilentlyContinue

Write-Output ''
Write-Output "─────────────────────────────────────"
Write-Output "Results: $($script:Pass) passed  $($script:Fail) failed  $($script:Skip) skipped"

if ($script:Fail -gt 0) {
    Write-Output 'FAIL'
    exit 1
}

Write-Output 'PASS'
exit 0
