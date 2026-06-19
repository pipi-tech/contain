Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$RepoRoot = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$Contain = Join-Path $RepoRoot 'bin' 'contain.ps1'
$TempRoot = Join-Path ([IO.Path]::GetTempPath()) "contain-targets-$([guid]::NewGuid().ToString('N'))"
$Original = @{
    Targets = $env:CONTAIN_TARGETS_DIR
    Registry = $env:CONTAIN_TARGET_REGISTRY_DIR
    Locks = $env:CONTAIN_TARGET_LOCK_DIR
    Discovery = $env:CONTAIN_DISCOVERY_DIR
}
$Passed = 0
$Failed = 0

function Invoke-TestContain {
    param([string[]]$Arguments)
    $output = @(& pwsh -NoLogo -NoProfile -File $Contain @Arguments 2>&1)
    return @{ Code = $LASTEXITCODE; Text = $output -join "`n" }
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

function Get-TargetDirectory {
    param([string]$Name)
    $index = Import-Csv -LiteralPath (Join-Path $env:CONTAIN_TARGET_REGISTRY_DIR 'names.tsv') -Delimiter "`t"
    $row = $index | Where-Object { $_.name -ieq $Name } | Select-Object -First 1
    if (-not $row) { throw "target not indexed: $Name" }
    return Join-Path $env:CONTAIN_TARGETS_DIR $row.target_id
}

try {
    $env:CONTAIN_TARGETS_DIR = Join-Path $TempRoot 'targets'
    $env:CONTAIN_TARGET_REGISTRY_DIR = Join-Path $TempRoot 'registry'
    $env:CONTAIN_TARGET_LOCK_DIR = Join-Path $TempRoot 'locks'
    $env:CONTAIN_DISCOVERY_DIR = Join-Path $TempRoot 'discovery'
    New-Item -ItemType Directory -Path $env:CONTAIN_DISCOVERY_DIR -Force | Out-Null
    $discovery = @(
        "observed_at`thost`tos`tscope`tengine`ttarget`tparent_target`tlayer`tcapability`tavailability`tpermission`tversion`tevidence",
        "2026-06-19T20:00:00Z`ttest-host`twindows`ttarget`twsl`tkali-linux`twsl`t2`tdiscover-depth`tavailable`tgranted`t2`ttest evidence"
    ) -join "`n"
    Set-Content -LiteralPath (Join-Path $env:CONTAIN_DISCOVERY_DIR 'targets.tsv') -Value $discovery

    Test-Case 'dry-run writes no target files' {
        $result = Invoke-TestContain @('target', 'create', 'dry.one', '--dry-run')
        if ($result.Code -ne 0) { throw "exit=$($result.Code)" }
        if ($result.Text -notmatch 'dry-run') { throw 'missing dry-run output' }
        if ((Test-Path $env:CONTAIN_TARGETS_DIR) -and (Get-ChildItem $env:CONTAIN_TARGETS_DIR -Force)) { throw 'dry-run wrote target' }
    }

    Test-Case 'reserved target name is refused' {
        $result = Invoke-TestContain @('target', 'create', 'list', '--yes')
        if ($result.Code -ne 1 -or $result.Text -notmatch 'reserved') { throw 'reserved name was not refused cleanly' }
    }

    Test-Case 'empty target creates detached immutable trunk' {
        $result = Invoke-TestContain @('target', 'create', 'empty.one', '--yes')
        if ($result.Code -ne 0) { throw "exit=$($result.Code): $($result.Text)" }
        $directory = Get-TargetDirectory 'empty.one'
        $init = Get-Content -Raw (Join-Path $directory 'trunk/init.json') | ConvertFrom-Json -Depth 30
        $state = Get-Content -Raw (Join-Path $directory 'state/current.json') | ConvertFrom-Json -Depth 30
        if ($init.target_id -notmatch '^[0-9a-f-]{36}$') { throw 'invalid UUID' }
        if ($state.display_state -ne 'detached') { throw "state=$($state.display_state)" }
        if (-not (Test-Path (Join-Path $directory 'trunk/init.sha256'))) { throw 'missing hash' }
    }

    Test-Case 'case-insensitive duplicate target name is refused' {
        $result = Invoke-TestContain @('target', 'create', 'EMPTY.ONE', '--yes')
        if ($result.Code -ne 1 -or $result.Text -notmatch 'already exists') { throw 'duplicate was not refused' }
    }

    Test-Case 'discovered target adopts evidence into quarantine' {
        $result = Invoke-TestContain @('target', 'adopt', 'red.beam', '--engine', 'wsl', '--source', 'kali-linux', '--quarantine', 'unknown source', '--yes')
        if ($result.Code -ne 0) { throw "exit=$($result.Code): $($result.Text)" }
        $directory = Get-TargetDirectory 'red.beam'
        $init = Get-Content -Raw (Join-Path $directory 'trunk/init.json') | ConvertFrom-Json -Depth 30
        $state = Get-Content -Raw (Join-Path $directory 'state/current.json') | ConvertFrom-Json -Depth 30
        if ($state.lifecycle -ne 'quarantined') { throw 'target not quarantined' }
        if ($init.trunk.source.evidence.record.target -ne 'kali-linux') { throw 'discovery evidence not copied' }
        if ($init.trunk.source.engine_attributes.wsl.distribution -ne 'kali-linux') { throw 'WSL attributes missing' }
    }

    Test-Case 'release restores attached_new without changing trunk hash' {
        $before = (Invoke-TestContain @('target', 'check', 'red.beam')).Text
        $result = Invoke-TestContain @('target', 'release', 'red.beam', '--yes')
        $after = (Invoke-TestContain @('target', 'check', 'red.beam')).Text
        if ($result.Code -ne 0 -or $result.Text -notmatch 'attached_new') { throw 'release did not restore attached_new' }
        if ($before -notmatch 'status: ok' -or $after -notmatch 'status: ok') { throw 'trunk integrity changed' }
    }

    Test-Case 'old attachment reports attached_old' {
        $result = Invoke-TestContain @('target', 'create', 'old.branch', '--source-kind', 'history', '--engine', 'wsl', '--source', 'old-native', '--attachment', 'old', '--history-root', 'root-1', '--yes')
        if ($result.Code -ne 0 -or $result.Text -notmatch 'attached_old') { throw "old attachment failed: $($result.Text)" }
    }

    Test-Case 'object-form status resolves logical target' {
        $result = Invoke-TestContain @('red.beam', 'status')
        if ($result.Code -ne 0 -or $result.Text -notmatch 'target id:' -or $result.Text -notmatch 'attached_new') { throw 'object status did not resolve logical target' }
    }

    Test-Case 'tampered trunk fails integrity check' {
        $result = Invoke-TestContain @('target', 'create', 'tamper.one', '--yes')
        if ($result.Code -ne 0) { throw 'could not create tamper target' }
        $directory = Get-TargetDirectory 'tamper.one'
        Add-Content -LiteralPath (Join-Path $directory 'trunk/init.json') -Value ' '
        $check = Invoke-TestContain @('target', 'check', 'tamper.one')
        if ($check.Code -ne 1 -or $check.Text -notmatch 'hash mismatch') { throw 'tampering was not detected' }
    }

    Test-Case 'detach and retire preserve immutable identity' {
        $detach = Invoke-TestContain @('target', 'detach', 'red.beam', '--yes')
        $retire = Invoke-TestContain @('target', 'retire', 'red.beam', '--yes')
        $check = Invoke-TestContain @('target', 'check', 'red.beam')
        if ($detach.Code -ne 0 -or $detach.Text -notmatch 'detached') { throw 'detach failed' }
        if ($retire.Code -ne 0 -or $retire.Text -notmatch 'retired') { throw 'retire failed' }
        if ($check.Code -ne 0) { throw 'identity failed after lifecycle changes' }
    }
} finally {
    foreach ($item in @(
        @{ Name = 'CONTAIN_TARGETS_DIR'; Value = $Original.Targets },
        @{ Name = 'CONTAIN_TARGET_REGISTRY_DIR'; Value = $Original.Registry },
        @{ Name = 'CONTAIN_TARGET_LOCK_DIR'; Value = $Original.Locks },
        @{ Name = 'CONTAIN_DISCOVERY_DIR'; Value = $Original.Discovery }
    )) {
        if ($null -eq $item.Value) { Remove-Item "Env:$($item.Name)" -ErrorAction SilentlyContinue }
        else { Set-Item "Env:$($item.Name)" $item.Value }
    }
    Remove-Item -LiteralPath $TempRoot -Recurse -Force -ErrorAction SilentlyContinue
}

Write-Output ''
Write-Output "Results: $Passed passed  $Failed failed"
if ($Failed -gt 0) { exit 1 }
Write-Output 'PASS'

