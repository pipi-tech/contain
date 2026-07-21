Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$RepoRoot = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$Contain = Join-Path $RepoRoot 'bin' 'contain.ps1'
$TempRoot = Join-Path ([System.IO.Path]::GetTempPath()) "contain-discovery-$([guid]::NewGuid().ToString('N'))"
$OriginalDiscoveryDir = $env:CONTAIN_DISCOVERY_DIR
$Passed = 0
$Failed = 0

function Invoke-TestContain {
    param([string[]]$Arguments)

    $output = @(& pwsh -NoLogo -NoProfile -ExecutionPolicy Bypass -File $Contain @Arguments 2>&1)
    return @{
        Code = $LASTEXITCODE
        Text = $output -join "`n"
    }
}

function Test-Case {
    param([string]$Name, [scriptblock]$Body)

    try {
        & $Body
        Write-Output "[PASS] $Name"
        $script:Passed++
    } catch {
        Write-Output "[FAIL] $Name`: $_"
        $script:Failed++
    }
}

try {
    $env:CONTAIN_DISCOVERY_DIR = $TempRoot

    Test-Case 'breadth dry-run shows probes without registry writes' {
        $result = Invoke-TestContain @('discover', 'breadth', '--dry-run')
        if ($result.Code -ne 0) { throw "exit=$($result.Code)" }
        if ($result.Text -notmatch '\[plan\] wsl') { throw 'missing WSL plan' }
        if (Test-Path -LiteralPath $TempRoot) { throw 'dry-run wrote discovery registry' }
    }

    Test-Case 'breadth records engine observations without targets' {
        $result = Invoke-TestContain @('discover', 'breadth', '--yes')
        if ($result.Code -ne 0) { throw "exit=$($result.Code)" }
        $enginePath = Join-Path $TempRoot 'engines.tsv'
        $targetPath = Join-Path $TempRoot 'targets.tsv'
        if (-not (Test-Path -LiteralPath $enginePath)) { throw 'missing engines.tsv' }
        if (Test-Path -LiteralPath $targetPath) { throw 'breadth wrote target observations' }
        $rows = @(Import-Csv -LiteralPath $enginePath -Delimiter "`t")
        if (-not ($rows | Where-Object { $_.engine -eq 'wsl' })) { throw 'missing WSL observation' }
    }

    Test-Case 'WSL depth records approved target observations' {
        if (-not (Get-Command wsl.exe -ErrorAction SilentlyContinue)) { return }
        $result = Invoke-TestContain @('discover', 'engine', 'wsl', '--yes')
        if ($result.Code -ne 0) { throw "exit=$($result.Code): $($result.Text)" }
        $targetPath = Join-Path $TempRoot 'targets.tsv'
        if (-not (Test-Path -LiteralPath $targetPath)) { throw 'missing targets.tsv' }
        $rows = @(Import-Csv -LiteralPath $targetPath -Delimiter "`t")
        if ($rows.Count -lt 1) { throw 'no WSL target observations' }
        if ($rows[0].permission -ne 'granted') { throw 'depth permission not recorded' }
        foreach ($field in @('source_kind', 'source_ref', 'source_digest', 'os_id')) {
            if ($rows[0].PSObject.Properties.Name -notcontains $field) { throw "missing provenance field: $field" }
        }
    }

    Test-Case 'show reads persisted observations' {
        $result = Invoke-TestContain @('discover', 'show')
        if ($result.Code -ne 0) { throw "exit=$($result.Code)" }
        if ($result.Text -notmatch 'Engines:' -or $result.Text -notmatch 'Targets:') { throw 'missing show sections' }
    }

    Test-Case 'unsupported depth adapter exits 1 with stable text' {
        $result = Invoke-TestContain @('discover', 'engine', 'virtualbox', '--yes')
        if ($result.Code -ne 1) { throw "expected exit 1, got $($result.Code)" }
        if ($result.Text -notmatch 'depth adapter not implemented') { throw 'missing stable adapter error' }
    }

    Test-Case 'registry write failure exits 1 with stable text' {
        $blockedPath = Join-Path $TempRoot 'blocked'
        New-Item -ItemType Directory -Path $TempRoot -Force | Out-Null
        Set-Content -LiteralPath $blockedPath -Value 'file blocks directory creation'
        $env:CONTAIN_DISCOVERY_DIR = $blockedPath
        $result = Invoke-TestContain @('discover', 'breadth', '--yes')
        if ($result.Code -ne 1) { throw "expected exit 1, got $($result.Code)" }
        if ($result.Text -notmatch 'contain discover:') { throw 'missing stable discovery error' }
        $env:CONTAIN_DISCOVERY_DIR = $TempRoot
    }
} finally {
    if ($null -eq $OriginalDiscoveryDir) {
        Remove-Item Env:CONTAIN_DISCOVERY_DIR -ErrorAction SilentlyContinue
    } else {
        $env:CONTAIN_DISCOVERY_DIR = $OriginalDiscoveryDir
    }
    Remove-Item -LiteralPath $TempRoot -Recurse -Force -ErrorAction SilentlyContinue
}

Write-Output ''
Write-Output "Results: $Passed passed  $Failed failed"
if ($Failed -gt 0) { exit 1 }
Write-Output 'PASS'
