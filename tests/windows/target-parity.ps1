param(
    [string]$Distro = $(if ($env:CONTAIN_TEST_WSL_DISTRO) { $env:CONTAIN_TEST_WSL_DISTRO } else { 'kali-linux' })
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$RepoRoot = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$Contain = Join-Path $RepoRoot 'bin' 'contain.ps1'
$TempRoot = Join-Path $RepoRoot 'tests' '_artifacts' "target-parity-$([guid]::NewGuid().ToString('N'))"
$Original = @{
    Targets = $env:CONTAIN_TARGETS_DIR
    Registry = $env:CONTAIN_TARGET_REGISTRY_DIR
    Locks = $env:CONTAIN_TARGET_LOCK_DIR
}

function ConvertTo-WslPath {
    param([string]$WindowsPath)
    $full = [IO.Path]::GetFullPath($WindowsPath)
    if ($full -notmatch '^([A-Za-z]):\\(.*)$') { throw "cannot convert path to WSL: $full" }
    return "/mnt/$($Matches[1].ToLowerInvariant())/$($Matches[2].Replace('\', '/'))"
}

function Invoke-WindowsContain {
    param([string[]]$Arguments)
    $output = @(& pwsh -NoLogo -NoProfile -File $Contain @Arguments 2>&1)
    if ($LASTEXITCODE -ne 0) { throw "Windows contain failed: $($output -join "`n")" }
    return $output -join "`n"
}

try {
    $env:CONTAIN_TARGETS_DIR = Join-Path $TempRoot 'targets'
    $env:CONTAIN_TARGET_REGISTRY_DIR = Join-Path $TempRoot 'registry'
    $env:CONTAIN_TARGET_LOCK_DIR = Join-Path $TempRoot 'locks'

    Invoke-WindowsContain @('target', 'create', 'windows.seed', '--yes') | Out-Null

    $repoWsl = ConvertTo-WslPath $RepoRoot
    $targetsWsl = ConvertTo-WslPath $env:CONTAIN_TARGETS_DIR
    $registryWsl = ConvertTo-WslPath $env:CONTAIN_TARGET_REGISTRY_DIR
    $locksWsl = ConvertTo-WslPath $env:CONTAIN_TARGET_LOCK_DIR
    $linuxScript = @"
export CONTAIN_TARGETS_DIR='$targetsWsl'
export CONTAIN_TARGET_REGISTRY_DIR='$registryWsl'
export CONTAIN_TARGET_LOCK_DIR='$locksWsl'
cd '$repoWsl'
bash bin/contain target check windows.seed
bash bin/contain target create linux.seed --yes
bash bin/contain target check linux.seed
"@
    $encoded = [Convert]::ToBase64String([Text.Encoding]::UTF8.GetBytes($linuxScript))
    $linuxOutput = @(& wsl.exe -d $Distro -- bash -lc "echo $encoded | base64 -d | bash" 2>&1)
    if ($LASTEXITCODE -ne 0) { throw "Linux parity flow failed: $($linuxOutput -join "`n")" }
    if (($linuxOutput -join "`n") -notmatch 'target: windows.seed[\s\S]*status: ok') { throw 'Linux did not verify Windows trunk' }

    $windowsCheck = Invoke-WindowsContain @('target', 'check', 'linux.seed')
    if ($windowsCheck -notmatch 'status: ok') { throw 'Windows did not verify Linux trunk' }

    $index = Import-Csv -LiteralPath (Join-Path $env:CONTAIN_TARGET_REGISTRY_DIR 'names.tsv') -Delimiter "`t"
    if (@($index).Count -ne 2) { throw "expected two parity targets, found $(@($index).Count)" }

    Write-Output '[PASS] Linux verifies Windows-created immutable trunk'
    Write-Output '[PASS] Windows verifies Linux-created immutable trunk'
    Write-Output '[PASS] Shared registry rebuild contains both targets'
    Write-Output ''
    Write-Output 'PASS'
} finally {
    foreach ($item in @(
        @{ Name = 'CONTAIN_TARGETS_DIR'; Value = $Original.Targets },
        @{ Name = 'CONTAIN_TARGET_REGISTRY_DIR'; Value = $Original.Registry },
        @{ Name = 'CONTAIN_TARGET_LOCK_DIR'; Value = $Original.Locks }
    )) {
        if ($null -eq $item.Value) { Remove-Item "Env:$($item.Name)" -ErrorAction SilentlyContinue }
        else { Set-Item "Env:$($item.Name)" $item.Value }
    }
    Remove-Item -LiteralPath $TempRoot -Recurse -Force -ErrorAction SilentlyContinue
}

