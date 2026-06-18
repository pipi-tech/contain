<#
.SYNOPSIS
    Contain.Plugins.List - 'list' command plugin.
#>

Set-StrictMode -Version Latest

function Import-ContainListBackends {
    param([string]$RepoRoot)

    $backendsDir = Join-Path $RepoRoot 'lib-win' 'Contain.Backends'
    foreach ($be in @('Wsl', 'Docker', 'HyperV', 'Auto')) {
        $mp = Join-Path $backendsDir "$be.psm1"
        if (Test-Path $mp) {
            Import-Module $mp -Force -DisableNameChecking -Global -ErrorAction SilentlyContinue
        }
    }
}

function Invoke-ContainListCategories {
    Write-Output 'contain list categories'
    Write-Output ''
    Write-Output ("  {0,-16} {1}" -f 'category', 'purpose')
    Write-Output ("  {0,-16} {1}" -f ('-' * 16), ('-' * 44))
    Write-Output ("  {0,-16} {1}" -f 'target', 'Backend workloads; default for contain list')
    Write-Output ("  {0,-16} {1}" -f 'engine', 'Backend adapters and availability')
    Write-Output ("  {0,-16} {1}" -f 'snap', 'Recorded snapshot artifacts')
    Write-Output ("  {0,-16} {1}" -f 'plugin', 'Loaded contain command plugins')
    Write-Output ("  {0,-16} {1}" -f 'targetSession', 'Runtime session records')
    Write-Output ("  {0,-16} {1}" -f 'list', 'List categories')
    Write-Output ''
    return 0
}

function Invoke-ContainListTargets {
    param(
        [string]$RepoRoot,
        [hashtable]$Config
    )

    Import-ContainListBackends -RepoRoot $RepoRoot

    $backend = Get-ActiveBackend -Config $Config
    if (-not $backend) {
        Write-Output 'contain: no supported Windows backend available.'
        Write-Output "  Run 'contain check' to diagnose."
        return 1
    }

    switch ($backend) {
        'wsl'    { return Invoke-WslList   -Config $Config }
        'docker' { return Invoke-DockerList -Config $Config }
        'hyperv' { return Invoke-HyperVList -Config $Config }
        default  {
            Write-Output "contain: unknown backend '$backend'"
            return 1
        }
    }
}

function Invoke-ContainListEngines {
    param(
        [string]$RepoRoot,
        [hashtable]$Config,
        [string[]]$ListArgs = @()
    )

    Import-ContainListBackends -RepoRoot $RepoRoot

    $argList = @()
    if ($null -ne $ListArgs) {
        $argList = @($ListArgs)
    }
    $verbose = $argList -contains 'verbose' -or $argList -contains '--verbose' -or $argList -contains '-v'

    $activeBackend = Get-ActiveBackend -Config $Config
    $rows = @(
        @{
            Name = 'wsl'; OS = 'windows'; Level = '2'; Probe = (Test-WslAvailable)
            Check = 'yes'; List = 'yes'; StatusCapability = 'yes'; Start = 'yes'; Stop = 'yes'; Enter = 'yes'; Snap = 'partial'
        },
        @{
            Name = 'docker'; OS = 'windows'; Level = '2'; Probe = (Test-DockerAvailable)
            Check = 'detect'; List = 'planned'; StatusCapability = 'planned'; Start = 'planned'; Stop = 'planned'; Enter = 'planned'; Snap = 'planned'
        },
        @{
            Name = 'hyperv'; OS = 'windows'; Level = '3'; Probe = (Test-HyperVAvailable)
            Check = 'detect'; List = 'planned'; StatusCapability = 'planned'; Start = 'planned'; Stop = 'planned'; Enter = 'planned'; Snap = 'planned'
        }
    )

    Write-Output 'contain list engine'
    Write-Output ''

    if ($verbose) {
        Write-Output ("  {0,-8} {1,-8} {2,-5} {3,-10} {4,-6} {5,-8} {6,-8} {7,-8} {8,-8} {9,-8} {10}" -f 'engine', 'os', 'level', 'status', 'check', 'list', 'status', 'start', 'stop', 'enter', 'snap')
        Write-Output ("  {0,-8} {1,-8} {2,-5} {3,-10} {4,-6} {5,-8} {6,-8} {7,-8} {8,-8} {9,-8} {10}" -f ('-' * 8), ('-' * 8), ('-' * 5), ('-' * 10), ('-' * 6), ('-' * 8), ('-' * 8), ('-' * 8), ('-' * 8), ('-' * 8), ('-' * 8))
    } else {
        Write-Output ("  {0,-8} {1,-8} {2,-5} {3,-10} {4,-8} {5}" -f 'engine', 'os', 'level', 'status', 'active', 'capabilities')
        Write-Output ("  {0,-8} {1,-8} {2,-5} {3,-10} {4,-8} {5}" -f ('-' * 8), ('-' * 8), ('-' * 5), ('-' * 10), ('-' * 8), ('-' * 32))
    }

    foreach ($row in $rows) {
        $probe = $row.Probe
        $status = if ($probe.Available) { 'available' } else { 'missing' }
        $active = if ($activeBackend -eq $row.Name) { 'yes' } else { 'no' }

        if ($verbose) {
            Write-Output ("  {0,-8} {1,-8} {2,-5} {3,-10} {4,-6} {5,-8} {6,-8} {7,-8} {8,-8} {9,-8} {10}" -f $row.Name, $row.OS, $row.Level, $status, $row.Check, $row.List, $row.StatusCapability, $row.Start, $row.Stop, $row.Enter, $row.Snap)
        } elseif ($probe.Available) {
            Write-Output ("  {0,-8} {1,-8} {2,-5} {3,-10} {4,-8} {5}" -f $row.Name, $row.OS, $row.Level, $status, $active, 'check,list,status,start,stop,enter,snap')
        }

        if ($verbose -and -not $probe.Available -and $probe.Detail) {
            Write-Output ("    detail: {0}" -f $probe.Detail)
        }
    }

    if (-not $verbose -and -not ($rows | Where-Object { $_.Probe.Available })) {
        Write-Output '  no available engines found'
        Write-Output "  Run 'contain list engine verbose' to show planned adapters."
    }

    Write-Output ''
    return 0
}

function Invoke-ContainListSnaps {
    param([string]$RepoRoot)

    $snapRoot = Join-Path $RepoRoot 'data' 'snaps'

    Write-Output 'contain list snap'
    Write-Output ''

    if (-not (Test-Path $snapRoot)) {
        Write-Output '  no snaps found'
        Write-Output ''
        return 0
    }

    $snapFiles = @(Get-ChildItem -LiteralPath $snapRoot -Recurse -File -ErrorAction SilentlyContinue | Sort-Object FullName)
    if ($snapFiles.Count -eq 0) {
        Write-Output '  no snaps found'
        Write-Output ''
        return 0
    }

    Write-Output ("  {0,-10} {1,-24} {2}" -f 'engine', 'target', 'snap')
    Write-Output ("  {0,-10} {1,-24} {2}" -f ('-' * 10), ('-' * 24), ('-' * 32))

    foreach ($file in $snapFiles) {
        $relative = [System.IO.Path]::GetRelativePath($snapRoot, $file.FullName)
        $parts = $relative -split '[\\/]'
        $engine = if ($parts.Count -ge 1) { $parts[0] } else { 'unknown' }
        $target = if ($parts.Count -ge 2) { $parts[1] } else { '-' }
        Write-Output ("  {0,-10} {1,-24} {2}" -f $engine, $target, $file.Name)
    }

    Write-Output ''
    return 0
}

function Invoke-ContainListPluginsCategory {
    Write-Output 'contain list plugin'
    Write-Output ''
    Write-Output ("  {0,-14} {1,-12} {2,-16} {3}" -f 'plugin', 'type', 'commands', 'description')
    Write-Output ("  {0,-14} {1,-12} {2,-16} {3}" -f ('-' * 14), ('-' * 12), ('-' * 16), ('-' * 32))

    foreach ($plugin in Get-AllPlugins) {
        Write-Output ("  {0,-14} {1,-12} {2,-16} {3}" -f $plugin.PluginName, $plugin.PluginType, $plugin.Commands, $plugin.Description)
    }

    Write-Output ''
    return 0
}

function Invoke-ContainListTargetSessions {
    param([string]$RepoRoot)

    $sessionRoot = Join-Path $RepoRoot 'data' 'sessions'

    Write-Output 'contain list targetSession'
    Write-Output ''

    if (-not (Test-Path $sessionRoot)) {
        Write-Output '  no target sessions recorded yet'
        Write-Output ''
        return 0
    }

    $sessionFiles = @(Get-ChildItem -LiteralPath $sessionRoot -Recurse -File -ErrorAction SilentlyContinue | Sort-Object FullName)
    if ($sessionFiles.Count -eq 0) {
        Write-Output '  no target sessions recorded yet'
        Write-Output ''
        return 0
    }

    foreach ($file in $sessionFiles) {
        Write-Output ("  {0}" -f ([System.IO.Path]::GetRelativePath($sessionRoot, $file.FullName)))
    }

    Write-Output ''
    return 0
}

function Invoke-ContainList {
    param(
        [string]$RepoRoot,
        [hashtable]$Config,
        [string[]]$CommandArgs = @()
    )

    $argsList = @()
    if ($null -ne $CommandArgs) {
        $argsList = @($CommandArgs)
    }

    $category = if ($argsList.Count -ge 1 -and $argsList[0]) { $argsList[0] } else { 'target' }
    $rest = if ($argsList.Count -gt 1) { @($argsList[1..($argsList.Count - 1)]) } else { @() }

    switch ($category) {
        'target'        { return Invoke-ContainListTargets -RepoRoot $RepoRoot -Config $Config }
        'targets'       { return Invoke-ContainListTargets -RepoRoot $RepoRoot -Config $Config }
        'engine'        { return Invoke-ContainListEngines -RepoRoot $RepoRoot -Config $Config -ListArgs $rest }
        'engines'       { return Invoke-ContainListEngines -RepoRoot $RepoRoot -Config $Config -ListArgs $rest }
        'snap'          { return Invoke-ContainListSnaps -RepoRoot $RepoRoot }
        'snaps'         { return Invoke-ContainListSnaps -RepoRoot $RepoRoot }
        'plugin'        { return Invoke-ContainListPluginsCategory }
        'plugins'       { return Invoke-ContainListPluginsCategory }
        'targetSession' { return Invoke-ContainListTargetSessions -RepoRoot $RepoRoot }
        'targetSessions'{ return Invoke-ContainListTargetSessions -RepoRoot $RepoRoot }
        'session'       { return Invoke-ContainListTargetSessions -RepoRoot $RepoRoot }
        'sessions'      { return Invoke-ContainListTargetSessions -RepoRoot $RepoRoot }
        'list'          { return Invoke-ContainListCategories }
        'category'      { return Invoke-ContainListCategories }
        'categories'    { return Invoke-ContainListCategories }
        default  {
            Write-Output "contain: unknown list category '$category'"
            Write-Output "Usage: contain list [target|engine|snap|plugin|targetSession|list]"
            return 1
        }
    }
}

Register-Command -Command 'list' -PluginName 'list' -Handler 'Invoke-ContainList' `
    -Path 'lib-win/Contain.Plugins/List.psm1' -ParallelSafe $true -MutatesState $false `
    -Description 'List workloads for active backend/mechanism'

Register-Plugin -PluginName 'list' -PluginType 'command' -Commands @('list') `
    -Path 'lib-win/Contain.Plugins/List.psm1' -Handler 'Invoke-ContainList' `
    -ParallelSafe $true -MutatesState $false -Description 'List command plugin'

Export-ModuleMember -Function Invoke-ContainList
