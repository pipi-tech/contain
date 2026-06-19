Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$RepoRoot = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$Contain = Join-Path $RepoRoot 'bin' 'contain.ps1'
$TempRoot = Join-Path ([System.IO.Path]::GetTempPath()) "contain-init-$([guid]::NewGuid().ToString('N'))"
$TempProfile = Join-Path $TempRoot 'profile.ps1'
$OriginalProfileOverride = $env:CONTAIN_PROFILE_PATH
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
    param(
        [string]$Name,
        [scriptblock]$Body
    )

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
    New-Item -ItemType Directory -Path $TempRoot -Force | Out-Null
    $env:CONTAIN_PROFILE_PATH = $TempProfile

    Test-Case 'shell dry-run shows plan without writing profile' {
        $result = Invoke-TestContain @('init', '--mode', 'shell', '--dry-run', '--yes')
        if ($result.Code -ne 0) { throw "exit=$($result.Code)" }
        if ($result.Text -notmatch [regex]::Escape('Shell setup plan:')) { throw 'missing shell plan' }
        if (Test-Path -LiteralPath $TempProfile) { throw 'dry-run wrote profile' }
    }

    Test-Case 'shell setup is idempotent' {
        $first = Invoke-TestContain @('init', '--mode', 'shell', '--yes')
        $second = Invoke-TestContain @('init', '--mode', 'shell', '--yes')
        if ($first.Code -ne 0 -or $second.Code -ne 0) { throw 'setup failed' }
        $loaderPath = (Join-Path $RepoRoot 'shell' 'contain.ps1').Replace("'", "''")
        $expected = ". '$loaderPath'"
        $matches = @(Get-Content -LiteralPath $TempProfile | Where-Object { $_ -eq $expected })
        if ($matches.Count -ne 1) { throw "expected one loader line, found $($matches.Count)" }
    }

    Test-Case 'PATH dry-run does not mutate user PATH' {
        $before = [Environment]::GetEnvironmentVariable('Path', 'User')
        $result = Invoke-TestContain @('init', '--mode', 'path', '--dry-run', '--yes')
        $after = [Environment]::GetEnvironmentVariable('Path', 'User')
        if ($result.Code -ne 0) { throw "exit=$($result.Code)" }
        if ($result.Text -notmatch [regex]::Escape('PATH setup plan:')) { throw 'missing PATH plan' }
        if ($before -ne $after) { throw 'dry-run changed user PATH' }
    }

    Test-Case 'invalid mode fails cleanly' {
        $result = Invoke-TestContain @('init', '--mode', 'invalid', '--yes')
        if ($result.Code -ne 1) { throw "expected exit 1, got $($result.Code)" }
        if ($result.Text -notmatch 'invalid mode') { throw 'missing stable error text' }
    }
} finally {
    if ($null -eq $OriginalProfileOverride) {
        Remove-Item Env:CONTAIN_PROFILE_PATH -ErrorAction SilentlyContinue
    } else {
        $env:CONTAIN_PROFILE_PATH = $OriginalProfileOverride
    }
    Remove-Item -LiteralPath $TempRoot -Recurse -Force -ErrorAction SilentlyContinue
}

Write-Output ''
Write-Output "Results: $Passed passed  $Failed failed"
if ($Failed -gt 0) { exit 1 }
Write-Output 'PASS'

