<#
.SYNOPSIS
    Consented breadth and depth discovery for Windows engines.
#>

Set-StrictMode -Version Latest

$script:DiscoveryHeader = @(
    'observed_at', 'host', 'os', 'scope', 'engine', 'target', 'parent_target',
    'layer', 'capability', 'availability', 'permission', 'version', 'evidence'
    'source_kind', 'source_ref', 'source_digest', 'os_id'
) -join "`t"

function Get-ContainDiscoveryDirectory {
    param([string]$RepoRoot)

    if ($env:CONTAIN_DISCOVERY_DIR) {
        return $env:CONTAIN_DISCOVERY_DIR
    }

    return Join-Path $RepoRoot 'data' 'registry' 'windows' 'discovery'
}

function ConvertTo-ContainDiscoveryField {
    param($Value)

    if ($null -eq $Value) { return '' }
    return ($Value.ToString() -replace "[`t`r`n]", ' ').Trim()
}

function New-ContainDiscoveryRecord {
    param(
        [string]$Scope,
        [string]$Engine,
        [string]$Target = '',
        [string]$ParentTarget = '',
        [string]$Layer = '',
        [string]$Capability = '',
        [string]$Availability = 'unknown',
        [string]$Permission = 'not-required',
        [string]$Version = '',
        [string]$Evidence = '',
        [string]$SourceKind = '',
        [string]$SourceRef = '',
        [string]$SourceDigest = '',
        [string]$OsId = ''
    )

    return [pscustomobject]@{
        observed_at  = [DateTime]::UtcNow.ToString('o')
        host         = [Environment]::MachineName
        os           = 'windows'
        scope        = $Scope
        engine       = $Engine
        target       = $Target
        parent_target = $ParentTarget
        layer        = $Layer
        capability   = $Capability
        availability = $Availability
        permission   = $Permission
        version      = $Version
        evidence     = $Evidence
        source_kind  = $SourceKind
        source_ref   = $SourceRef
        source_digest = $SourceDigest
        os_id        = $OsId
    }
}

function Save-ContainDiscoveryRecords {
    param(
        [string]$RepoRoot,
        [ValidateSet('engines', 'targets')]
        [string]$Kind,
        [object[]]$Records
    )

    $directory = Get-ContainDiscoveryDirectory -RepoRoot $RepoRoot
    if (-not (Test-Path -LiteralPath $directory)) {
        New-Item -ItemType Directory -Path $directory -Force | Out-Null
    }

    $lines = @($script:DiscoveryHeader)
    foreach ($record in @($Records)) {
        $fields = @(
            $record.observed_at, $record.host, $record.os, $record.scope,
            $record.engine, $record.target, $record.parent_target, $record.layer,
            $record.capability, $record.availability, $record.permission,
            $record.version, $record.evidence, $record.source_kind,
            $record.source_ref, $record.source_digest, $record.os_id
        ) | ForEach-Object { ConvertTo-ContainDiscoveryField $_ }
        $lines += $fields -join "`t"
    }

    $path = Join-Path $directory "$Kind.tsv"
    [System.IO.File]::WriteAllText($path, ($lines -join "`n") + "`n", [System.Text.Encoding]::UTF8)
    return $path
}

function Get-ContainWindowsDiscoveryCatalog {
    return @(
        @{ Name = 'wsl'; Level = '2'; Kind = 'feature'; Indicator = 'wsl.exe'; Depth = $true },
        @{ Name = 'hyperv'; Level = '3'; Kind = 'module'; Indicator = 'Hyper-V'; Depth = $true },
        @{ Name = 'windows-containers'; Level = '2'; Kind = 'feature'; Indicator = 'hcsdiag.exe'; Depth = $false },
        @{ Name = 'docker'; Level = '2'; Kind = 'command'; Indicator = 'docker.exe'; Depth = $true },
        @{ Name = 'podman'; Level = '2'; Kind = 'command'; Indicator = 'podman.exe'; Depth = $false },
        @{ Name = 'rancher-desktop'; Level = '2'; Kind = 'command'; Indicator = 'rdctl.exe'; Depth = $false },
        @{ Name = 'containerd'; Level = '2'; Kind = 'command'; Indicator = 'nerdctl.exe'; Depth = $false },
        @{ Name = 'virtualbox'; Level = '3'; Kind = 'command'; Indicator = 'VBoxManage.exe'; Depth = $false },
        @{ Name = 'vmware'; Level = '3'; Kind = 'command'; Indicator = 'vmrun.exe'; Depth = $false },
        @{ Name = 'qemu'; Level = '3'; Kind = 'command'; Indicator = 'qemu-system-x86_64.exe'; Depth = $false },
        @{ Name = 'multipass'; Level = '3'; Kind = 'command'; Indicator = 'multipass.exe'; Depth = $false },
        @{ Name = 'proxmox-remote'; Level = '4'; Kind = 'remote'; Indicator = 'configuration required'; Depth = $false },
        @{ Name = 'libvirt-remote'; Level = '3'; Kind = 'remote'; Indicator = 'configuration required'; Depth = $false },
        @{ Name = 'firecracker'; Level = '2'; Kind = 'unsupported'; Indicator = 'Linux/KVM host required'; Depth = $false }
    )
}

function Invoke-ContainWindowsBreadthProbe {
    param([hashtable]$Entry)

    $availability = 'unknown'
    $permission = 'not-required'
    $evidence = ''

    switch ($Entry.Kind) {
        'command' {
            $command = Get-Command $Entry.Indicator -ErrorAction SilentlyContinue | Select-Object -First 1
            if ($command) {
                $availability = 'available'
                $permission = if ($Entry.Depth) { 'required-for-depth' } else { 'not-required' }
                $evidence = "command:$($command.Source)"
            } else {
                $availability = 'missing-installable'
                $evidence = "command-missing:$($Entry.Indicator)"
            }
        }
        'feature' {
            $command = Get-Command $Entry.Indicator -ErrorAction SilentlyContinue | Select-Object -First 1
            if ($command) {
                $availability = 'available'
                $permission = if ($Entry.Depth) { 'required-for-depth' } else { 'not-required' }
                $evidence = "feature-indicator:$($command.Source)"
            } else {
                $availability = 'disabled'
                $evidence = "feature-indicator-missing:$($Entry.Indicator)"
            }
        }
        'module' {
            $module = Get-Module -ListAvailable -Name $Entry.Indicator -ErrorAction SilentlyContinue | Select-Object -First 1
            if ($module) {
                $availability = 'available'
                $permission = 'required-for-depth'
                $evidence = "module:$($module.Path)"
            } else {
                $availability = 'disabled'
                $evidence = "module-missing:$($Entry.Indicator)"
            }
        }
        'remote' {
            $availability = 'unknown'
            $permission = 'required-for-depth'
            $evidence = $Entry.Indicator
        }
        'unsupported' {
            $availability = 'unsupported'
            $evidence = $Entry.Indicator
        }
    }

    return New-ContainDiscoveryRecord -Scope 'engine' -Engine $Entry.Name `
        -Layer $Entry.Level -Capability 'discover-breadth' `
        -Availability $availability -Permission $permission -Evidence $evidence
}

function Write-ContainDiscoveryEngineTable {
    param([object[]]$Records)

    Write-Output ("  {0,-20} {1,-6} {2,-22} {3,-20} {4}" -f 'engine', 'level', 'availability', 'permission', 'evidence')
    Write-Output ("  {0,-20} {1,-6} {2,-22} {3,-20} {4}" -f ('-' * 20), ('-' * 6), ('-' * 22), ('-' * 20), ('-' * 28))
    foreach ($record in $Records) {
        Write-Output ("  {0,-20} {1,-6} {2,-22} {3,-20} {4}" -f $record.engine, $record.layer, $record.availability, $record.permission, $record.evidence)
    }
}

function Write-ContainDiscoveryTargetTable {
    param([object[]]$Records)

    if (@($Records).Count -eq 0) {
        Write-Output '  no targets found'
        return
    }

    Write-Output ("  {0,-14} {1,-28} {2,-18} {3,-10} {4}" -f 'engine', 'target', 'availability', 'version', 'evidence')
    Write-Output ("  {0,-14} {1,-28} {2,-18} {3,-10} {4}" -f ('-' * 14), ('-' * 28), ('-' * 18), ('-' * 10), ('-' * 24))
    foreach ($record in $Records) {
        Write-Output ("  {0,-14} {1,-28} {2,-18} {3,-10} {4}" -f $record.engine, $record.target, $record.availability, $record.version, $record.evidence)
    }
}

function Confirm-ContainDiscovery {
    param(
        [string]$Prompt,
        [bool]$Approved,
        [bool]$DryRun
    )

    if ($DryRun -or $Approved) { return $true }
    $answer = Read-Host "$Prompt [y/N]"
    return $answer -match '^(?i:y|yes)$'
}

function Invoke-ContainDiscoverWindowsBreadth {
    param(
        [string]$RepoRoot,
        [bool]$Approved,
        [bool]$DryRun
    )

    Write-Output 'contain discover breadth (Windows)'
    Write-Output ''
    Write-Output 'Plan: inspect local command, module, and feature-indicator presence.'
    Write-Output 'Boundary: no workload enumeration, remote connection, or mutation.'
    Write-Output ''

    if ($DryRun) {
        foreach ($entry in Get-ContainWindowsDiscoveryCatalog) {
            Write-Output ("  [plan] {0,-20} {1}:{2}" -f $entry.Name, $entry.Kind, $entry.Indicator)
        }
        return 0
    }

    if (-not (Confirm-ContainDiscovery -Prompt 'Allow read-only breadth discovery?' -Approved $Approved -DryRun $false)) {
        Write-Output 'contain discovery cancelled; no breadth probes were run.'
        return 0
    }

    $records = @(Get-ContainWindowsDiscoveryCatalog | ForEach-Object { Invoke-ContainWindowsBreadthProbe -Entry $_ })
    $path = Save-ContainDiscoveryRecords -RepoRoot $RepoRoot -Kind 'engines' -Records $records
    Write-ContainDiscoveryEngineTable -Records $records
    Write-Output ''
    Write-Output "  recorded: $path"

    if (-not $Approved) {
        foreach ($record in $records | Where-Object { $_.availability -eq 'available' -and $_.permission -eq 'required-for-depth' }) {
            $answer = Read-Host "Inspect targets for engine '$($record.engine)'? [y/N]"
            if ($answer -match '^(?i:y|yes)$') {
                Write-Output ''
                $depthResult = @(Invoke-ContainDiscoverWindowsDepth -RepoRoot $RepoRoot -Engine $record.engine -Approved $true -DryRun $false)
                $depthExit = if ($depthResult.Count -gt 0 -and $depthResult[-1] -is [int]) { [int]$depthResult[-1] } else { 0 }
                $depthOutputCount = if ($depthResult.Count -gt 0 -and $depthResult[-1] -is [int]) { $depthResult.Count - 1 } else { $depthResult.Count }
                for ($i = 0; $i -lt $depthOutputCount; $i++) {
                    Write-Output $depthResult[$i]
                }
                if ($depthExit -ne 0) {
                    Write-Output "  depth discovery for '$($record.engine)' failed with exit $depthExit"
                }
            }
        }
    }

    return 0
}

function Get-ContainWslDiscoveryTargets {
    param([string]$RepoRoot)

    $raw = @(& wsl.exe --list --verbose 2>&1)
    if ($LASTEXITCODE -ne 0) {
        throw "wsl.exe --list --verbose exited $LASTEXITCODE"
    }

    $distros = @(Parse-WslList -Raw $raw)
    $receiptDirectory = if ($env:CONTAIN_SETUP_RECEIPT_DIR) {
        $env:CONTAIN_SETUP_RECEIPT_DIR
    } else {
        Join-Path (Join-Path (Join-Path (Join-Path (Join-Path $RepoRoot 'data') 'registry') 'windows') 'setup') 'wsl'
    }
    return @($distros | ForEach-Object {
        $receipt = $null
        $receiptPath = Join-Path $receiptDirectory "$($_.Name.ToLowerInvariant()).json"
        if (Test-Path -LiteralPath $receiptPath) {
            try {
                $candidate = Get-Content -Raw -LiteralPath $receiptPath | ConvertFrom-Json -Depth 10
                if ($candidate.engine -eq 'wsl' -and $candidate.native_id -ieq $_.Name) { $receipt = $candidate }
            } catch {
                $receipt = $null
            }
        }
        $receiptEvidence = if ($receipt) { "; provisioned=$($receipt.source_kind):$($receipt.os_id)" } else { '' }
        New-ContainDiscoveryRecord -Scope 'target' -Engine 'wsl' -Target $_.Name `
            -ParentTarget 'wsl' -Layer '2' -Capability 'discover-depth' `
            -Availability 'available' -Permission 'granted' -Version $_.Version `
            -Evidence "wsl.exe --list --verbose; state=$($_.State); default=$($_.Default)$receiptEvidence" `
            -SourceKind $(if ($receipt) { $receipt.source_kind } else { '' }) `
            -SourceRef $(if ($receipt) { $receipt.source_ref } else { '' }) `
            -SourceDigest $(if ($receipt) { $receipt.source_digest } else { '' }) `
            -OsId $(if ($receipt) { $receipt.os_id } else { '' })
    })
}

function Get-ContainDockerDiscoveryTargets {
    $raw = @(& docker.exe ps -a --format '{{json .}}' 2>&1)
    if ($LASTEXITCODE -ne 0) {
        throw "docker.exe ps exited ${LASTEXITCODE}: $($raw -join ' ')"
    }

    $records = @()
    foreach ($line in $raw) {
        if (-not $line) { continue }
        $item = $line | ConvertFrom-Json -ErrorAction Stop
        $records += New-ContainDiscoveryRecord -Scope 'target' -Engine 'docker' -Target $item.Names `
            -ParentTarget 'docker' -Layer '2' -Capability 'discover-depth' `
            -Availability 'available' -Permission 'granted' -Version $item.Image `
            -Evidence "docker ps -a; state=$($item.State); status=$($item.Status)"
    }
    return $records
}

function Get-ContainHyperVDiscoveryTargets {
    Import-Module Hyper-V -ErrorAction Stop
    $vms = @(Get-VM -ErrorAction Stop)
    return @($vms | ForEach-Object {
        New-ContainDiscoveryRecord -Scope 'target' -Engine 'hyperv' -Target $_.Name `
            -ParentTarget 'hyperv' -Layer '3' -Capability 'discover-depth' `
            -Availability 'available' -Permission 'granted' -Version $_.Version `
            -Evidence "Get-VM; state=$($_.State); generation=$($_.Generation)"
    })
}

function Invoke-ContainDiscoverWindowsDepth {
    param(
        [string]$RepoRoot,
        [string]$Engine,
        [bool]$Approved,
        [bool]$DryRun
    )

    $supported = @('wsl', 'docker', 'hyperv')
    if ($Engine -notin $supported) {
        Write-Output "contain discover: depth adapter not implemented for engine '$Engine'"
        return 1
    }

    Write-Output "contain discover engine $Engine (Windows)"
    Write-Output ''
    Write-Output "Plan: enumerate read-only target identity and state through $Engine."
    Write-Output 'Boundary: no enter, start, stop, snapshot, import, export, or mutation.'
    Write-Output ''

    if ($DryRun) {
        Write-Output "  [plan] enumerate targets through engine '$Engine'"
        return 0
    }

    if (-not (Confirm-ContainDiscovery -Prompt "Allow read-only depth discovery for '$Engine'?" -Approved $Approved -DryRun $false)) {
        Write-Output "contain discovery cancelled; engine '$Engine' was not inspected."
        return 0
    }

    try {
        $records = switch ($Engine) {
            'wsl' { @(Get-ContainWslDiscoveryTargets -RepoRoot $RepoRoot) }
            'docker' { @(Get-ContainDockerDiscoveryTargets) }
            'hyperv' { @(Get-ContainHyperVDiscoveryTargets) }
        }

        $path = Save-ContainDiscoveryRecords -RepoRoot $RepoRoot -Kind 'targets' -Records $records
        Write-ContainDiscoveryTargetTable -Records $records
        Write-Output ''
        Write-Output "  recorded: $path"
        return 0
    } catch {
        $message = ConvertTo-ContainDiscoveryField $_
        $availability = if ($message -match '(?i)access|privilege|permission|denied') { 'permission-required' } else { 'error' }
        $permission = if ($availability -eq 'permission-required') { 'denied' } else { 'granted' }
        $record = New-ContainDiscoveryRecord -Scope 'target' -Engine $Engine -ParentTarget $Engine `
            -Capability 'discover-depth' -Availability $availability -Permission $permission `
            -Evidence $message
        $path = Save-ContainDiscoveryRecords -RepoRoot $RepoRoot -Kind 'targets' -Records @($record)
        Write-ContainDiscoveryTargetTable -Records @($record)
        Write-Output ''
        Write-Output "  recorded: $path"
        return 1
    }
}

function Import-ContainDiscoveryTsv {
    param([string]$Path)

    if (-not (Test-Path -LiteralPath $Path)) { return @() }
    return @(Import-Csv -LiteralPath $Path -Delimiter "`t")
}

function Invoke-ContainDiscoverWindowsShow {
    param([string]$RepoRoot)

    $directory = Get-ContainDiscoveryDirectory -RepoRoot $RepoRoot
    $engines = @(Import-ContainDiscoveryTsv -Path (Join-Path $directory 'engines.tsv'))
    $targets = @(Import-ContainDiscoveryTsv -Path (Join-Path $directory 'targets.tsv'))

    Write-Output 'contain discover show (Windows)'
    Write-Output ''
    Write-Output 'Engines:'
    if ($engines.Count -eq 0) { Write-Output '  no breadth observations recorded' } else { Write-ContainDiscoveryEngineTable -Records $engines }
    Write-Output ''
    Write-Output 'Targets:'
    Write-ContainDiscoveryTargetTable -Records $targets
    Write-Output ''
    return 0
}

function Get-ContainDiscoveryFlags {
    param([string[]]$FlagArgs)

    $approved = $false
    $dryRun = $false
    foreach ($arg in @($FlagArgs)) {
        switch ($arg) {
            '--yes' { $approved = $true }
            '-y' { $approved = $true }
            '--dry-run' { $dryRun = $true }
            default { throw "unknown argument: $arg" }
        }
    }
    return @{ Approved = $approved; DryRun = $dryRun }
}

function Invoke-ContainDiscover {
    param(
        [string]$RepoRoot,
        [hashtable]$Config,
        [string[]]$CommandArgs = @()
    )

    $argsList = @($CommandArgs)
    $action = if ($argsList.Count -gt 0) { $argsList[0] } else { 'breadth' }

    try {
        switch ($action) {
            'breadth' {
                $flags = Get-ContainDiscoveryFlags -FlagArgs @($argsList | Select-Object -Skip 1)
                return Invoke-ContainDiscoverWindowsBreadth -RepoRoot $RepoRoot -Approved $flags.Approved -DryRun $flags.DryRun
            }
            'engine' {
                if ($argsList.Count -lt 2 -or -not $argsList[1]) {
                    Write-Output 'contain discover: missing required argument <engine>'
                    Write-Output 'Usage: contain discover engine <engine> [--yes] [--dry-run]'
                    return 1
                }
                $flags = Get-ContainDiscoveryFlags -FlagArgs @($argsList | Select-Object -Skip 2)
                return Invoke-ContainDiscoverWindowsDepth -RepoRoot $RepoRoot -Engine $argsList[1].ToLowerInvariant() -Approved $flags.Approved -DryRun $flags.DryRun
            }
            'show' { return Invoke-ContainDiscoverWindowsShow -RepoRoot $RepoRoot }
            'help' {
                Write-Output 'Usage:'
                Write-Output '  contain discover breadth [--yes] [--dry-run]'
                Write-Output '  contain discover engine <engine> [--yes] [--dry-run]'
                Write-Output '  contain discover show'
                return 0
            }
            default {
                Write-Output "contain discover: unknown action '$action'"
                return 1
            }
        }
    } catch {
        Write-Output "contain discover: $($_.Exception.Message)"
        return 1
    }
}

Register-Command -Command 'discover' -PluginName 'discover' -Handler 'Invoke-ContainDiscover' `
    -Path 'lib-win/Contain.Plugins/Discover.psm1' -ParallelSafe $false -MutatesState $true `
    -Description 'Run consented breadth or per-engine depth discovery'

Register-Plugin -PluginName 'discover' -PluginType 'command' -Commands @('discover') `
    -Path 'lib-win/Contain.Plugins/Discover.psm1' -Handler 'Invoke-ContainDiscover' `
    -ParallelSafe $false -MutatesState $true `
    -Description 'Consented backend discovery command plugin'

Export-ModuleMember -Function Invoke-ContainDiscover
