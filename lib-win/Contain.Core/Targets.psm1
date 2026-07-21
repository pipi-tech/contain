<#
.SYNOPSIS
    Immutable target trunks and mutable target state for contain.
#>

Set-StrictMode -Version Latest

$script:TargetIndexHeader = "name_key`tname`ttarget_id`tlifecycle`tattachment_mode`tdisplay_state`tengine`tnative_id`tcreated_at`tupdated_at"
$script:ReservedTargetNames = @(
    'help', 'version', 'plugins', 'check', 'list', 'status', 'start', 'stop',
    'enter', 'snap', 'events', 'timing', 'init', 'discover', 'target', 'engine',
    'quarantine', 'release', 'retire', 'detach', 'setup', 'examples'
)

function Get-ContainTargetsDirectory {
    param([string]$RepoRoot)
    if ($env:CONTAIN_TARGETS_DIR) { return $env:CONTAIN_TARGETS_DIR }
    return Join-Path $RepoRoot 'data' 'targets' 'by-id'
}

function Get-ContainTargetRegistryDirectory {
    param([string]$RepoRoot)
    if ($env:CONTAIN_TARGET_REGISTRY_DIR) { return $env:CONTAIN_TARGET_REGISTRY_DIR }
    return Join-Path $RepoRoot 'data' 'registry' 'targets'
}

function Get-ContainTargetLockDirectory {
    param([string]$RepoRoot)
    if ($env:CONTAIN_TARGET_LOCK_DIR) { return $env:CONTAIN_TARGET_LOCK_DIR }
    return Join-Path $RepoRoot 'data' 'locks' 'targets'
}

function Initialize-ContainTargetDirectories {
    param([string]$RepoRoot)
    foreach ($directory in @(
        (Get-ContainTargetsDirectory -RepoRoot $RepoRoot),
        (Get-ContainTargetRegistryDirectory -RepoRoot $RepoRoot),
        (Get-ContainTargetLockDirectory -RepoRoot $RepoRoot)
    )) {
        if (-not (Test-Path -LiteralPath $directory)) {
            New-Item -ItemType Directory -Path $directory -Force | Out-Null
        }
    }
}

function Test-ContainTargetName {
    param([string]$Name)

    if (-not $Name -or $Name -notmatch '^[A-Za-z0-9][A-Za-z0-9._-]{0,62}$') {
        return @{ Valid = $false; Detail = 'name must be 1-63 ASCII letters, numbers, dot, dash, or underscore' }
    }
    if ($script:ReservedTargetNames -contains $Name.ToLowerInvariant()) {
        return @{ Valid = $false; Detail = "name '$Name' is reserved by the contain grammar" }
    }
    return @{ Valid = $true; Detail = '' }
}

function ConvertTo-ContainOrderedMap {
    param($InputObject)

    $result = [ordered]@{}
    if ($null -eq $InputObject) { return $result }
    foreach ($property in $InputObject.PSObject.Properties) {
        $result[$property.Name] = $property.Value
    }
    return $result
}

function ConvertTo-ContainJson {
    param($InputObject, [switch]$Compressed)
    if ($Compressed) { return $InputObject | ConvertTo-Json -Depth 30 -Compress }
    return $InputObject | ConvertTo-Json -Depth 30
}

function Write-ContainUtf8File {
    param([string]$Path, [string]$Content)
    $directory = Split-Path -Parent $Path
    if (-not (Test-Path -LiteralPath $directory)) {
        New-Item -ItemType Directory -Path $directory -Force | Out-Null
    }
    [System.IO.File]::WriteAllText($Path, $Content.TrimEnd("`r", "`n") + "`n", [System.Text.UTF8Encoding]::new($false))
}

function Get-ContainSha256 {
    param([string]$Path)
    return (Get-FileHash -LiteralPath $Path -Algorithm SHA256).Hash.ToLowerInvariant()
}

function Get-ContainStringSha256 {
    param([string]$Value)
    $bytes = [System.Text.Encoding]::UTF8.GetBytes($Value)
    $hash = [System.Security.Cryptography.SHA256]::HashData($bytes)
    return ([Convert]::ToHexString($hash)).ToLowerInvariant()
}

function Enter-ContainTargetRegistryLock {
    param([string]$RepoRoot, [int]$TimeoutMilliseconds = 5000)

    Initialize-ContainTargetDirectories -RepoRoot $RepoRoot
    $lockPath = Join-Path (Get-ContainTargetLockDirectory -RepoRoot $RepoRoot) 'registry.lock'
    $started = [Environment]::TickCount64
    while (([Environment]::TickCount64 - $started) -lt $TimeoutMilliseconds) {
        try {
            return [System.IO.File]::Open($lockPath, 'OpenOrCreate', 'ReadWrite', 'None')
        } catch [System.IO.IOException] {
            Start-Sleep -Milliseconds 100
        }
    }
    throw 'target registry lock timed out'
}

function Get-ContainTargetDirectories {
    param([string]$RepoRoot)
    $root = Get-ContainTargetsDirectory -RepoRoot $RepoRoot
    if (-not (Test-Path -LiteralPath $root)) { return @() }
    return @(Get-ChildItem -LiteralPath $root -Directory | Where-Object { $_.Name -notlike '.tmp-*' })
}

function Get-ContainTargetRecord {
    param([string]$RepoRoot, [string]$NameOrId)

    foreach ($directory in Get-ContainTargetDirectories -RepoRoot $RepoRoot) {
        $initPath = Join-Path $directory.FullName 'trunk' 'init.json'
        $statePath = Join-Path $directory.FullName 'state' 'current.json'
        if (-not (Test-Path -LiteralPath $initPath)) { continue }
        try {
            $init = Get-Content -Raw -LiteralPath $initPath | ConvertFrom-Json -Depth 30
            if ($init.target_id -ieq $NameOrId -or $init.name -ieq $NameOrId) {
                $state = if (Test-Path -LiteralPath $statePath) {
                    Get-Content -Raw -LiteralPath $statePath | ConvertFrom-Json -Depth 30
                } else { $null }
                return @{ Directory = $directory.FullName; InitPath = $initPath; StatePath = $statePath; Init = $init; State = $state }
            }
        } catch {
            continue
        }
    }
    return $null
}

function Test-ContainTargetExists {
    param([string]$RepoRoot, [string]$NameOrId)
    return $null -ne (Get-ContainTargetRecord -RepoRoot $RepoRoot -NameOrId $NameOrId)
}

function Get-ContainTargetBackendActionGuard {
    param([string]$RepoRoot, [string]$NameOrId, [string]$Action)

    $record = Get-ContainTargetRecord -RepoRoot $RepoRoot -NameOrId $NameOrId
    if (-not $record) { return @{ IsLogical = $false; Allowed = $true; Detail = '' } }
    $integrity = Test-ContainTargetIntegrity -RepoRoot $RepoRoot -NameOrId $NameOrId
    if (-not $integrity.Valid) {
        return @{
            IsLogical = $true
            Allowed = $false
            Detail = "logical target '$($record.Init.name)' integrity failed: $($integrity.Detail)"
        }
    }
    if (-not $record.State) {
        return @{ IsLogical = $true; Allowed = $false; Detail = "logical target '$($record.Init.name)' state is missing" }
    }
    if ($record.State.lifecycle -eq 'quarantined' -and $Action -ne 'status') {
        return @{
            IsLogical = $true
            Allowed = $false
            Detail = "logical target '$($record.Init.name)' is quarantined; '$Action' is denied until release"
        }
    }
    if ($record.State.lifecycle -in @('detached', 'retired')) {
        return @{
            IsLogical = $true
            Allowed = $false
            Detail = "logical target '$($record.Init.name)' is $($record.State.lifecycle); '$Action' requires an attached realization"
        }
    }
    if ($Action -eq 'snap') {
        return @{
            IsLogical = $true
            Allowed = $false
            Detail = "logical target '$($record.Init.name)' snapshot routing is reserved for the Phase C6 Snap hook"
        }
    }

    $branchId = $record.State.current_branch_id
    $nodeId = $record.State.current_node_id
    if (-not $branchId -or -not $nodeId) {
        return @{ IsLogical = $true; Allowed = $false; Detail = "logical target '$($record.Init.name)' has no current attachment history node" }
    }

    $branchFiles = @(Get-ChildItem -LiteralPath (Join-Path $record.Directory 'branches') -Filter 'branch.json' -File -Recurse -ErrorAction SilentlyContinue)
    $branch = $null
    $branchPath = $null
    foreach ($candidate in $branchFiles) {
        try {
            $value = Get-Content -Raw -LiteralPath $candidate.FullName | ConvertFrom-Json -Depth 30
            if ($value.branch_id -eq $branchId) {
                $branch = $value
                $branchPath = $candidate.FullName
                break
            }
        } catch { continue }
    }
    if (-not $branch) {
        return @{ IsLogical = $true; Allowed = $false; Detail = "logical target '$($record.Init.name)' current branch '$branchId' is missing" }
    }

    $nodePath = Join-Path (Split-Path -Parent $branchPath) 'nodes' $nodeId 'node.json'
    if (-not (Test-Path -LiteralPath $nodePath)) {
        return @{ IsLogical = $true; Allowed = $false; Detail = "logical target '$($record.Init.name)' current node '$nodeId' is missing" }
    }
    try {
        $node = Get-Content -Raw -LiteralPath $nodePath | ConvertFrom-Json -Depth 30
    } catch {
        return @{ IsLogical = $true; Allowed = $false; Detail = "logical target '$($record.Init.name)' current node '$nodeId' is invalid" }
    }

    if ($branch.target_id -ne $record.Init.target_id -or $node.target_id -ne $record.Init.target_id -or $node.branch_id -ne $branchId) {
        return @{ IsLogical = $true; Allowed = $false; Detail = "logical target '$($record.Init.name)' attachment history does not match its identity" }
    }
    if ($record.Init.trunk.attachment.branch_id -ne $branchId -or
        $record.Init.trunk.source.engine -ne $branch.engine -or
        $record.Init.trunk.source.native_id -ne $node.source_native_id) {
        return @{ IsLogical = $true; Allowed = $false; Detail = "logical target '$($record.Init.name)' current route does not match its immutable trunk attachment" }
    }
    if ($record.State.current_engine -ne $branch.engine -or $record.State.current_native_id -ne $node.source_native_id) {
        return @{ IsLogical = $true; Allowed = $false; Detail = "logical target '$($record.Init.name)' mutable route does not match immutable attachment history" }
    }

    return @{
        IsLogical = $true
        Allowed = $true
        Detail = ''
        Name = $record.Init.name
        TargetId = $record.Init.target_id
        Engine = $branch.engine
        NativeId = $node.source_native_id
        Lifecycle = $record.State.lifecycle
        DisplayState = $record.State.display_state
    }
}

function Get-ContainTargetDisplayState {
    param([string]$Lifecycle, [string]$AttachmentMode)
    if ($Lifecycle -eq 'attached') { return "attached_$AttachmentMode" }
    return $Lifecycle
}

function Update-ContainTargetIndex {
    param([string]$RepoRoot)

    Initialize-ContainTargetDirectories -RepoRoot $RepoRoot
    $lines = @($script:TargetIndexHeader)
    foreach ($directory in Get-ContainTargetDirectories -RepoRoot $RepoRoot) {
        $initPath = Join-Path $directory.FullName 'trunk' 'init.json'
        $hashPath = Join-Path $directory.FullName 'trunk' 'init.sha256'
        $statePath = Join-Path $directory.FullName 'state' 'current.json'
        if (-not (Test-Path -LiteralPath $initPath) -or -not (Test-Path -LiteralPath $hashPath) -or -not (Test-Path -LiteralPath $statePath)) { continue }
        try {
            $expected = ((Get-Content -Raw -LiteralPath $hashPath).Trim() -split '\s+')[0].ToLowerInvariant()
            if ($expected -ne (Get-ContainSha256 -Path $initPath)) { continue }
            $init = Get-Content -Raw -LiteralPath $initPath | ConvertFrom-Json -Depth 30
            $state = Get-Content -Raw -LiteralPath $statePath | ConvertFrom-Json -Depth 30
            $fields = @(
                $init.name.ToLowerInvariant(), $init.name, $init.target_id,
                $state.lifecycle, $state.attachment_mode, $state.display_state,
                $state.current_engine, $state.current_native_id,
                $init.created_at, $state.updated_at
            ) | ForEach-Object { if ($null -eq $_) { '' } else { $_.ToString() -replace "[`t`r`n]", ' ' } }
            $lines += $fields -join "`t"
        } catch {
            continue
        }
    }
    $path = Join-Path (Get-ContainTargetRegistryDirectory -RepoRoot $RepoRoot) 'names.tsv'
    Write-ContainUtf8File -Path $path -Content ($lines -join "`n")
    return $path
}

function Get-ContainDiscoveryEvidence {
    param([string]$RepoRoot, [string]$Engine, [string]$NativeId)

    $directory = if ($env:CONTAIN_DISCOVERY_DIR) {
        $env:CONTAIN_DISCOVERY_DIR
    } else {
        Join-Path $RepoRoot 'data' 'registry' 'windows' 'discovery'
    }
    $path = Join-Path $directory 'targets.tsv'
    if (-not (Test-Path -LiteralPath $path)) { return $null }
    $row = @(Import-Csv -LiteralPath $path -Delimiter "`t" | Where-Object {
        $_.engine -ieq $Engine -and $_.target -ieq $NativeId
    } | Select-Object -Last 1)
    if ($row.Count -eq 0) { return $null }
    return ConvertTo-ContainOrderedMap $row[0]
}

function New-ContainTargetManifestSet {
    param([hashtable]$Options)

    $targetId = [guid]::NewGuid().ToString().ToLowerInvariant()
    $branchId = if ($Options.Engine) { [guid]::NewGuid().ToString().ToLowerInvariant() } else { $null }
    $nodeId = if ($Options.Engine) { [guid]::NewGuid().ToString().ToLowerInvariant() } else { $null }
    $now = [DateTime]::UtcNow.ToString('o')
    $evidenceRecord = $Options.Evidence
    $evidenceJson = if ($null -eq $evidenceRecord) { '' } else { ConvertTo-ContainJson -InputObject $evidenceRecord -Compressed }
    $evidenceDigest = if ($evidenceJson) { "sha256:$(Get-ContainStringSha256 -Value $evidenceJson)" } else { $null }
    $engineAttributes = [ordered]@{}
    if ($Options.Engine) {
        $attributes = [ordered]@{ native_id = $Options.NativeId }
        if ($null -ne $evidenceRecord -and $evidenceRecord.Contains('version')) { $attributes.version = $evidenceRecord.version }
        if ($Options.Engine -eq 'wsl') {
            $attributes.distribution = $Options.NativeId
            foreach ($field in @('os_id', 'source_kind', 'source_ref', 'source_digest')) {
                if ($null -ne $evidenceRecord -and $evidenceRecord.Contains($field) -and $evidenceRecord[$field]) {
                    $attributes[$field] = $evidenceRecord[$field]
                }
            }
        }
        $engineAttributes[$Options.Engine] = $attributes
    }

    $recipe = [ordered]@{ schema = 'contain.recipe.v1'; kind = 'empty'; created_at = $now }
    $recipeJson = ConvertTo-ContainJson -InputObject $recipe
    $recipeDigest = "sha256:$(Get-ContainStringSha256 -Value ($recipeJson.TrimEnd("`r", "`n") + "`n"))"

    $init = [ordered]@{
        schema = 'contain.target.v1'
        target_id = $targetId
        name = $Options.Name
        created_at = $now
        trunk = [ordered]@{
            origin = $Options.Origin
            trust = $Options.Trust
            intent = [ordered]@{
                containment_level = $Options.Level
                protection = $Options.Protection
                kernel_isolation = $Options.Level -ge 2
                hardware_isolation = $Options.Level -ge 3
                network_isolation = $Options.Quarantine
                gpu_access = $false
                ram_isolation = $Options.Level -ge 3
                portable = $true
            }
            source = [ordered]@{
                kind = $Options.SourceKind
                engine = $Options.Engine
                native_id = $Options.NativeId
                host = if ($null -ne $evidenceRecord -and $evidenceRecord.Contains('host')) { $evidenceRecord.host } else { $null }
                evidence = [ordered]@{ digest = $evidenceDigest; record = $evidenceRecord }
                engine_attributes = $engineAttributes
            }
            recipe = [ordered]@{ kind = 'empty'; path = 'trunk/recipe/recipe.json'; digest = $recipeDigest }
            attachment = [ordered]@{
                mode = $Options.Attachment
                generation = if ($Options.Attachment -eq 'old') { 1 } else { 0 }
                branch_id = $branchId
                history_root_id = if ($Options.Attachment -eq 'new') { $branchId } else { $Options.HistoryRoot }
                parent_node_id = $Options.ParentNode
            }
            retention = [ordered]@{ retain_trunk = 'always'; on_realization_delete = 'require-snapshot' }
        }
    }

    $baseLifecycle = if ($Options.Engine -and $Options.NativeId) { 'attached' } else { 'detached' }
    $lifecycle = if ($Options.Quarantine) { 'quarantined' } else { $baseLifecycle }
    $state = [ordered]@{
        schema = 'contain.target-state.v1'
        target_id = $targetId
        lifecycle = $lifecycle
        attachment_mode = $Options.Attachment
        display_state = Get-ContainTargetDisplayState -Lifecycle $lifecycle -AttachmentMode $Options.Attachment
        current_engine = $Options.Engine
        current_native_id = $Options.NativeId
        current_branch_id = $branchId
        current_node_id = $nodeId
        updated_at = $now
        quarantine = [ordered]@{
            active = [bool]$Options.Quarantine
            reason = if ($Options.Quarantine) { $Options.QuarantineReason } else { $null }
            since = if ($Options.Quarantine) { $now } else { $null }
            previous_lifecycle = if ($Options.Quarantine) { $baseLifecycle } else { $null }
        }
    }

    $branch = if ($branchId) {
        [ordered]@{
            schema = 'contain.target-branch.v1'
            branch_id = $branchId
            target_id = $targetId
            engine = $Options.Engine
            history_root_id = if ($Options.Attachment -eq 'new') { $branchId } else { $Options.HistoryRoot }
            created_at = $now
        }
    } else { $null }
    $node = if ($nodeId) {
        [ordered]@{
            schema = 'contain.target-node.v1'
            node_id = $nodeId
            branch_id = $branchId
            target_id = $targetId
            kind = 'attachment'
            attachment_mode = $Options.Attachment
            parent_node_id = $Options.ParentNode
            source_native_id = $Options.NativeId
            created_at = $now
        }
    } else { $null }

    return @{
        TargetId = $targetId; BranchId = $branchId; NodeId = $nodeId
        Init = $init; State = $state; Recipe = $recipe; Branch = $branch; Node = $node
        InitJson = (ConvertTo-ContainJson $init); StateJson = (ConvertTo-ContainJson $state)
        RecipeJson = $recipeJson
        BranchJson = if ($branch) { ConvertTo-ContainJson $branch } else { $null }
        NodeJson = if ($node) { ConvertTo-ContainJson $node } else { $null }
    }
}

function New-ContainTarget {
    param([string]$RepoRoot, [hashtable]$Options)

    $validation = Test-ContainTargetName -Name $Options.Name
    if (-not $validation.Valid) { throw $validation.Detail }
    if ($Options.SourceKind -in @('discovered', 'history', 'import', 'peer') -and (-not $Options.Engine -or -not $Options.NativeId)) {
        throw "source kind '$($Options.SourceKind)' requires --engine and --source"
    }
    if ($Options.Attachment -eq 'old' -and -not $Options.HistoryRoot -and -not $Options.ParentNode) {
        throw "attachment 'old' requires --history-root or --parent-node"
    }
    if ($Options.SourceKind -eq 'discovered') {
        $Options.Evidence = Get-ContainDiscoveryEvidence -RepoRoot $RepoRoot -Engine $Options.Engine -NativeId $Options.NativeId
        if ($null -eq $Options.Evidence) { throw "no discovery evidence found for $($Options.Engine)/$($Options.NativeId)" }
    } else {
        $Options.Evidence = $null
    }

    $set = New-ContainTargetManifestSet -Options $Options
    if ($Options.DryRun) { return $set }

    $lock = $null
    $tempDirectory = $null
    try {
        $lock = Enter-ContainTargetRegistryLock -RepoRoot $RepoRoot
        if (Test-ContainTargetExists -RepoRoot $RepoRoot -NameOrId $Options.Name) {
            throw "target name '$($Options.Name)' already exists"
        }

        $targetsRoot = Get-ContainTargetsDirectory -RepoRoot $RepoRoot
        $tempDirectory = Join-Path $targetsRoot ".tmp-$($set.TargetId)-$PID"
        $finalDirectory = Join-Path $targetsRoot $set.TargetId
        if (Test-Path -LiteralPath $finalDirectory) { throw "target id '$($set.TargetId)' already exists" }

        $initPath = Join-Path $tempDirectory 'trunk' 'init.json'
        $hashPath = Join-Path $tempDirectory 'trunk' 'init.sha256'
        $recipePath = Join-Path $tempDirectory 'trunk' 'recipe' 'recipe.json'
        $statePath = Join-Path $tempDirectory 'state' 'current.json'
        Write-ContainUtf8File -Path $recipePath -Content $set.RecipeJson
        Write-ContainUtf8File -Path $initPath -Content $set.InitJson
        $initHash = Get-ContainSha256 -Path $initPath
        Write-ContainUtf8File -Path $hashPath -Content "$initHash  init.json"
        Write-ContainUtf8File -Path $statePath -Content $set.StateJson
        if ($set.BranchId) {
            $branchRoot = Join-Path $tempDirectory 'branches' $Options.Engine $set.BranchId
            $branchPath = Join-Path $branchRoot 'branch.json'
            $nodeRoot = Join-Path $branchRoot 'nodes' $set.NodeId
            $nodePath = Join-Path $nodeRoot 'node.json'
            $nodeHashPath = Join-Path $nodeRoot 'node.sha256'
            Write-ContainUtf8File -Path $branchPath -Content $set.BranchJson
            Write-ContainUtf8File -Path $nodePath -Content $set.NodeJson
            Write-ContainUtf8File -Path $nodeHashPath -Content "$(Get-ContainSha256 -Path $nodePath)  node.json"
        }
        [System.IO.Directory]::Move($tempDirectory, $finalDirectory)
        $tempDirectory = $null
        Update-ContainTargetIndex -RepoRoot $RepoRoot | Out-Null
        return $set
    } finally {
        if ($lock) { $lock.Dispose() }
        if ($tempDirectory -and (Test-Path -LiteralPath $tempDirectory)) {
            Remove-Item -LiteralPath $tempDirectory -Recurse -Force -ErrorAction SilentlyContinue
        }
    }
}

function Test-ContainTargetIntegrity {
    param([string]$RepoRoot, [string]$NameOrId)

    $record = Get-ContainTargetRecord -RepoRoot $RepoRoot -NameOrId $NameOrId
    if (-not $record) { return @{ Valid = $false; Detail = "target '$NameOrId' not found" } }
    $hashPath = Join-Path $record.Directory 'trunk' 'init.sha256'
    if (-not (Test-Path -LiteralPath $hashPath)) { return @{ Valid = $false; Detail = 'init.sha256 missing' } }
    $expected = ((Get-Content -Raw -LiteralPath $hashPath).Trim() -split '\s+')[0].ToLowerInvariant()
    $actual = Get-ContainSha256 -Path $record.InitPath
    if ($expected -ne $actual) { return @{ Valid = $false; Detail = "trunk hash mismatch: expected=$expected actual=$actual" } }
    if ($record.Init.schema -ne 'contain.target.v1') { return @{ Valid = $false; Detail = "unsupported trunk schema '$($record.Init.schema)'" } }
    if ($record.State -and $record.State.target_id -ne $record.Init.target_id) { return @{ Valid = $false; Detail = 'state target_id does not match trunk' } }
    foreach ($nodePath in @(Get-ChildItem -LiteralPath (Join-Path $record.Directory 'branches') -Filter 'node.json' -File -Recurse -ErrorAction SilentlyContinue)) {
        $nodeHashPath = Join-Path $nodePath.DirectoryName 'node.sha256'
        if (-not (Test-Path -LiteralPath $nodeHashPath)) { return @{ Valid = $false; Detail = "node hash missing: $($nodePath.FullName)" } }
        $nodeExpected = ((Get-Content -Raw -LiteralPath $nodeHashPath).Trim() -split '\s+')[0].ToLowerInvariant()
        $nodeActual = Get-ContainSha256 -Path $nodePath.FullName
        if ($nodeExpected -ne $nodeActual) { return @{ Valid = $false; Detail = "node hash mismatch: $($nodePath.FullName)" } }
    }
    return @{ Valid = $true; Detail = "sha256:$actual"; Record = $record }
}

function Set-ContainTargetState {
    param([string]$RepoRoot, [string]$NameOrId, [ValidateSet('quarantine', 'release', 'retire', 'detach')] [string]$Action, [string]$Reason = '')

    $lock = $null
    try {
        $lock = Enter-ContainTargetRegistryLock -RepoRoot $RepoRoot
        $record = Get-ContainTargetRecord -RepoRoot $RepoRoot -NameOrId $NameOrId
        if (-not $record) { throw "target '$NameOrId' not found" }
        $integrity = Test-ContainTargetIntegrity -RepoRoot $RepoRoot -NameOrId $NameOrId
        if (-not $integrity.Valid) { throw "target integrity failed: $($integrity.Detail)" }
        if (-not $record.State) { throw "target '$NameOrId' state is missing" }
        $state = $record.State
        $now = [DateTime]::UtcNow.ToString('o')

        switch ($Action) {
            'quarantine' {
                if ($state.lifecycle -ne 'quarantined') {
                    $state.quarantine.previous_lifecycle = $state.lifecycle
                }
                $state.lifecycle = 'quarantined'
                $state.quarantine.active = $true
                $state.quarantine.reason = if ($Reason) { $Reason } else { 'manual quarantine' }
                $state.quarantine.since = $now
            }
            'release' {
                if ($state.lifecycle -ne 'quarantined') { return $record }
                $state.lifecycle = if ($state.quarantine.previous_lifecycle) { $state.quarantine.previous_lifecycle } else { 'detached' }
                $state.quarantine.active = $false
                $state.quarantine.reason = $null
                $state.quarantine.since = $null
                $state.quarantine.previous_lifecycle = $null
            }
            'retire' {
                $state.lifecycle = 'retired'
                $state.quarantine.active = $false
                $state.quarantine.reason = $null
                $state.quarantine.since = $null
                $state.quarantine.previous_lifecycle = $null
            }
            'detach' {
                $state.lifecycle = 'detached'
                $state.current_engine = $null
                $state.current_native_id = $null
                $state.quarantine.active = $false
                $state.quarantine.reason = $null
                $state.quarantine.since = $null
                $state.quarantine.previous_lifecycle = $null
            }
        }
        $state.display_state = Get-ContainTargetDisplayState -Lifecycle $state.lifecycle -AttachmentMode $state.attachment_mode
        $state.updated_at = $now
        $json = ConvertTo-ContainJson $state
        $tempPath = "$($record.StatePath).tmp-$PID"
        Write-ContainUtf8File -Path $tempPath -Content $json
        [System.IO.File]::Move($tempPath, $record.StatePath, $true)
        Update-ContainTargetIndex -RepoRoot $RepoRoot | Out-Null
        return Get-ContainTargetRecord -RepoRoot $RepoRoot -NameOrId $record.Init.target_id
    } finally {
        if ($lock) { $lock.Dispose() }
    }
}

Export-ModuleMember -Function Get-ContainTargetsDirectory, Get-ContainTargetRegistryDirectory, `
    Initialize-ContainTargetDirectories, Test-ContainTargetName, Get-ContainTargetRecord, `
    Test-ContainTargetExists, Update-ContainTargetIndex, New-ContainTarget, `
    Test-ContainTargetIntegrity, Set-ContainTargetState, Get-ContainTargetBackendActionGuard
