<#
.SYNOPSIS
    Contain.Core.Loader - bootstrap, config loading, and runtime initialisation.
#>

Set-StrictMode -Version Latest

$script:ContainConfig   = $null
$script:ContainRepoRoot = $null

function Initialize-ContainCore {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [string]$RepoRoot
    )

    $script:ContainRepoRoot = $RepoRoot

    $script:ContainConfig = Import-ContainConfig -RepoRoot $RepoRoot

    if ($env:CONTAIN_WINDOWS_MECH)    { $script:ContainConfig.WindowsMechanism = $env:CONTAIN_WINDOWS_MECH }
    if ($env:CONTAIN_DEFAULT_BACKEND) { $script:ContainConfig.DefaultBackend    = $env:CONTAIN_DEFAULT_BACKEND }
    if ($env:CONTAIN_LOG_LEVEL)       { $script:ContainConfig.LogLevel          = $env:CONTAIN_LOG_LEVEL }

    Initialize-DataDirectories -RepoRoot $RepoRoot

    # Backend modules must be globally visible because command plugins call
    # backend functions from their own module scopes.
    Import-ContainBackendModules -RepoRoot $RepoRoot

    Register-ContainPlugins -RepoRoot $RepoRoot
}

function Get-ContainConfig {
    return $script:ContainConfig
}

function Get-ContainRepoRoot {
    return $script:ContainRepoRoot
}

function Import-ContainConfig {
    param([string]$RepoRoot)

    $defaultPath = Join-Path $RepoRoot 'config' 'defaults' 'contain.windows.psd1'
    $localPath   = Join-Path $RepoRoot 'config' 'local'    'contain.windows.local.psd1'

    if (-not (Test-Path $defaultPath)) {
        Write-Warning "contain: default config not found at $defaultPath - using built-in defaults."
        $cfg = Get-BuiltinDefaults
    } else {
        $cfg = Import-PowerShellDataFile -Path $defaultPath
        $cfg = ConvertTo-MutableHashtable $cfg
    }

    if (Test-Path $localPath) {
        $local = Import-PowerShellDataFile -Path $localPath
        $local = ConvertTo-MutableHashtable $local
        $cfg   = Merge-Hashtable -Base $cfg -Override $local
    }

    return $cfg
}

function Get-BuiltinDefaults {
    return @{
        Version          = '0.1.0'
        DefaultBackend   = 'auto'
        WindowsMechanism = 'auto'
        LogLevel         = 'info'
        Wsl    = @{ DefaultDistro = ''; TimeoutSeconds = 30 }
        Docker = @{ Context = 'default'; TimeoutSeconds = 30 }
        HyperV = @{ DefaultHost = 'localhost'; TimeoutSeconds = 60 }
        Check  = @{
            RequiredTools   = @('pwsh')
            OptionalTools   = @('wsl.exe', 'docker.exe')
            OptionalModules = @('Hyper-V')
        }
    }
}

function ConvertTo-MutableHashtable {
    param($InputObject)

    if ($InputObject -isnot [hashtable]) {
        return $InputObject
    }

    $ht = @{}

    foreach ($key in $InputObject.Keys) {
        $val = $InputObject[$key]
        if ($val -is [hashtable]) {
            $ht[$key] = ConvertTo-MutableHashtable $val
        } else {
            $ht[$key] = $val
        }
    }

    return $ht
}

function Merge-Hashtable {
    param(
        [hashtable]$Base,
        [hashtable]$Override
    )

    $result = ConvertTo-MutableHashtable $Base

    foreach ($key in $Override.Keys) {
        $ov = $Override[$key]
        if ($ov -is [hashtable] -and $result.ContainsKey($key) -and $result[$key] -is [hashtable]) {
            $result[$key] = Merge-Hashtable -Base $result[$key] -Override $ov
        } else {
            $result[$key] = $ov
        }
    }

    return $result
}

function Initialize-DataDirectories {
    param([string]$RepoRoot)

    $dirs = @(
        'data/events/streams',
        'data/timing/operation',
        'data/timing/architectural',
        'data/timing/workers',
        'data/timing/summaries',
        'data/registry/windows/commands',
        'data/registry/windows/plugins',
        'data/registry/windows/discovery',
        'data/registry/windows/setup/wsl',
        'data/registry/targets',
        'data/targets/by-id',
        'data/locks/targets',
        'data/snaps/wsl'
    )

    foreach ($rel in $dirs) {
        $full = Join-Path $RepoRoot ($rel -replace '/', [System.IO.Path]::DirectorySeparatorChar)
        if (-not (Test-Path $full)) {
            New-Item -ItemType Directory -Path $full -Force | Out-Null
        }
    }
}

function Import-ContainBackendModules {
    param([string]$RepoRoot)

    $backendsDir = Join-Path $RepoRoot 'lib-win' 'Contain.Backends'

    foreach ($backend in @('Wsl', 'Docker', 'HyperV', 'Auto')) {
        $modPath = Join-Path $backendsDir "$backend.psm1"

        if (Test-Path $modPath) {
            Import-Module $modPath -Force -DisableNameChecking -Global
        }
    }
}

Export-ModuleMember -Function Initialize-ContainCore, Get-ContainConfig, Get-ContainRepoRoot
