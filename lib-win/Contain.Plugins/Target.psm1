<#
.SYNOPSIS
    Logical target registry commands.
#>

Set-StrictMode -Version Latest

function Get-ContainTargetCreateOptions {
    param([string]$Action, [string]$Name, [string[]]$OptionArgs)

    $options = @{
        Name = $Name
        SourceKind = if ($Action -eq 'adopt') { 'discovered' } else { 'empty' }
        Engine = $null
        NativeId = $null
        Origin = 'local'
        Trust = 'unknown'
        Level = 2
        Protection = 'required'
        Attachment = 'new'
        HistoryRoot = $null
        ParentNode = $null
        Quarantine = $false
        QuarantineReason = $null
        Approved = $false
        DryRun = $false
    }

    $argsList = @($OptionArgs)
    for ($i = 0; $i -lt $argsList.Count; $i++) {
        $arg = $argsList[$i]
        switch ($arg) {
            '--engine' { if (++$i -ge $argsList.Count) { throw '--engine requires a value' }; $options.Engine = $argsList[$i].ToLowerInvariant() }
            '--source' { if (++$i -ge $argsList.Count) { throw '--source requires a value' }; $options.NativeId = $argsList[$i] }
            '--source-kind' { if (++$i -ge $argsList.Count) { throw '--source-kind requires a value' }; $options.SourceKind = $argsList[$i].ToLowerInvariant() }
            '--origin' { if (++$i -ge $argsList.Count) { throw '--origin requires a value' }; $options.Origin = $argsList[$i].ToLowerInvariant() }
            '--trust' { if (++$i -ge $argsList.Count) { throw '--trust requires a value' }; $options.Trust = $argsList[$i].ToLowerInvariant() }
            '--level' { if (++$i -ge $argsList.Count) { throw '--level requires a value' }; $options.Level = [int]$argsList[$i] }
            '--protection' { if (++$i -ge $argsList.Count) { throw '--protection requires a value' }; $options.Protection = $argsList[$i].ToLowerInvariant() }
            '--attachment' { if (++$i -ge $argsList.Count) { throw '--attachment requires a value' }; $options.Attachment = $argsList[$i].ToLowerInvariant() }
            '--history-root' { if (++$i -ge $argsList.Count) { throw '--history-root requires a value' }; $options.HistoryRoot = $argsList[$i] }
            '--parent-node' { if (++$i -ge $argsList.Count) { throw '--parent-node requires a value' }; $options.ParentNode = $argsList[$i] }
            '--quarantine' {
                $options.Quarantine = $true
                if (($i + 1) -lt $argsList.Count -and $argsList[$i + 1] -notlike '--*') { $i++; $options.QuarantineReason = $argsList[$i] }
            }
            '--yes' { $options.Approved = $true }
            '-y' { $options.Approved = $true }
            '--dry-run' { $options.DryRun = $true }
            default { throw "unknown argument: $arg" }
        }
    }

    if ($options.SourceKind -notin @('empty', 'template', 'discovered', 'history', 'import', 'peer')) { throw "invalid source kind '$($options.SourceKind)'" }
    if ($options.Origin -notin @('local', 'peer', 'remote', 'imported', 'unknown')) { throw "invalid origin '$($options.Origin)'" }
    if ($options.Trust -notin @('trusted', 'review-required', 'untrusted', 'unknown')) { throw "invalid trust '$($options.Trust)'" }
    if ($options.Level -lt 0) { throw 'level must be a non-negative integer' }
    if ($options.Protection -notin @('required', 'preferred', 'off')) { throw "invalid protection '$($options.Protection)'" }
    if ($options.Attachment -notin @('new', 'old')) { throw "invalid attachment '$($options.Attachment)'" }
    return $options
}

function Write-ContainTargetPlan {
    param([hashtable]$Options)
    Write-Output 'contain target plan'
    Write-Output ''
    Write-Output "  name:        $($Options.Name)"
    Write-Output "  source:      $($Options.SourceKind)"
    Write-Output "  engine:      $(if ($Options.Engine) { $Options.Engine } else { '-' })"
    Write-Output "  native id:   $(if ($Options.NativeId) { $Options.NativeId } else { '-' })"
    Write-Output "  trust:       $($Options.Trust)"
    Write-Output "  level:       $($Options.Level)"
    Write-Output "  attachment:  $($Options.Attachment)"
    Write-Output "  quarantine:  $($Options.Quarantine.ToString().ToLowerInvariant())"
    Write-Output '  retention:   trunk always; realization delete requires snapshot'
    Write-Output ''
}

function Confirm-ContainTargetMutation {
    param([string]$Prompt, [bool]$Approved)
    if ($Approved) { return $true }
    $answer = Read-Host "$Prompt [y/N]"
    return $answer -match '^(?i:y|yes)$'
}

function Invoke-ContainTargetCreate {
    param([string]$RepoRoot, [string]$Action, [string]$Name, [string[]]$OptionArgs)

    try {
        $options = Get-ContainTargetCreateOptions -Action $Action -Name $Name -OptionArgs $OptionArgs
        Write-ContainTargetPlan -Options $options
        if ($options.DryRun) {
            Write-Output '  dry-run: no target files were written'
            return 0
        }
        if (-not (Confirm-ContainTargetMutation -Prompt "Create immutable target '$Name'?" -Approved $options.Approved)) {
            Write-Output 'contain target creation cancelled.'
            return 0
        }
        $set = New-ContainTarget -RepoRoot $RepoRoot -Options $options
        Write-Output 'contain target created'
        Write-Output ''
        Write-Output "  name:          $($set.Init.name)"
        Write-Output "  target id:     $($set.TargetId)"
        Write-Output "  display state: $($set.State.display_state)"
        Write-Output "  engine:        $(if ($set.State.current_engine) { $set.State.current_engine } else { '-' })"
        return 0
    } catch {
        Write-Output "contain target: $($_.Exception.Message)"
        return 1
    }
}

function Invoke-ContainTargetList {
    param([string]$RepoRoot)

    try {
        $indexPath = Update-ContainTargetIndex -RepoRoot $RepoRoot
        $rows = @(Import-Csv -LiteralPath $indexPath -Delimiter "`t")
        Write-Output 'contain list target'
        Write-Output ''
        if ($rows.Count -eq 0) {
            Write-Output '  no contained targets registered'
            Write-Output "  Run 'contain discover show' to inspect native targets available for adoption."
            Write-Output ''
            return 0
        }
        Write-Output ("  {0,-22} {1,-38} {2,-16} {3,-12} {4}" -f 'name', 'target id', 'state', 'engine', 'native id')
        Write-Output ("  {0,-22} {1,-38} {2,-16} {3,-12} {4}" -f ('-' * 22), ('-' * 38), ('-' * 16), ('-' * 12), ('-' * 20))
        foreach ($row in $rows) {
            Write-Output ("  {0,-22} {1,-38} {2,-16} {3,-12} {4}" -f $row.name, $row.target_id, $row.display_state, $row.engine, $row.native_id)
        }
        Write-Output ''
        return 0
    } catch {
        Write-Output "contain target: $($_.Exception.Message)"
        return 1
    }
}

function Invoke-ContainTargetStatus {
    param([string]$RepoRoot, [string]$Name)

    $record = Get-ContainTargetRecord -RepoRoot $RepoRoot -NameOrId $Name
    if (-not $record) { Write-Output "contain target: target '$Name' not found"; return 1 }
    Write-Output 'contain target status'
    Write-Output ''
    Write-Output "  name:          $($record.Init.name)"
    Write-Output "  target id:     $($record.Init.target_id)"
    Write-Output "  display state: $($record.State.display_state)"
    Write-Output "  lifecycle:     $($record.State.lifecycle)"
    Write-Output "  attachment:    $($record.State.attachment_mode)"
    Write-Output "  engine:        $(if ($record.State.current_engine) { $record.State.current_engine } else { '-' })"
    Write-Output "  native id:     $(if ($record.State.current_native_id) { $record.State.current_native_id } else { '-' })"
    Write-Output "  trust:         $($record.Init.trunk.trust)"
    Write-Output "  quarantine:    $($record.State.quarantine.active.ToString().ToLowerInvariant())"
    if ($record.State.quarantine.active) { Write-Output "  reason:        $($record.State.quarantine.reason)" }
    Write-Output ''
    return 0
}

function Invoke-ContainTargetCheck {
    param([string]$RepoRoot, [string]$Name)
    try {
        $result = Test-ContainTargetIntegrity -RepoRoot $RepoRoot -NameOrId $Name
        Write-Output 'contain target check'
        Write-Output ''
        Write-Output "  target: $Name"
        Write-Output "  status: $(if ($result.Valid) { 'ok' } else { 'failed' })"
        Write-Output "  detail: $($result.Detail)"
        Write-Output ''
        return $(if ($result.Valid) { 0 } else { 1 })
    } catch {
        Write-Output "contain target: $($_.Exception.Message)"
        return 1
    }
}

function Invoke-ContainTargetStateAction {
    param([string]$RepoRoot, [string]$Action, [string]$Name, [string[]]$StateArgs)

    $approved = $StateArgs -contains '--yes' -or $StateArgs -contains '-y'
    $reasonParts = @($StateArgs | Where-Object { $_ -notin @('--yes', '-y') })
    $reason = $reasonParts -join ' '
    if ($Action -in @('release', 'retire', 'detach') -and -not (Confirm-ContainTargetMutation -Prompt "$Action target '$Name'?" -Approved $approved)) {
        Write-Output "contain target $Action cancelled."
        return 0
    }
    try {
        $record = Set-ContainTargetState -RepoRoot $RepoRoot -NameOrId $Name -Action $Action -Reason $reason
        Write-Output "contain target $Action"
        Write-Output ''
        Write-Output "  name:          $($record.Init.name)"
        Write-Output "  target id:     $($record.Init.target_id)"
        Write-Output "  display state: $($record.State.display_state)"
        Write-Output ''
        return 0
    } catch {
        Write-Output "contain target: $($_.Exception.Message)"
        return 1
    }
}

function Invoke-ContainTarget {
    param([string]$RepoRoot, [hashtable]$Config, [string[]]$CommandArgs = @())

    $argsList = @()
    if ($null -ne $CommandArgs) {
        $argsList = @($CommandArgs | Where-Object { $null -ne $_ -and $_ -ne '' })
    }
    $action = if ($argsList.Count -gt 0) { $argsList[0].ToLowerInvariant() } else { 'list' }
    switch ($action) {
        'list' { return Invoke-ContainTargetList -RepoRoot $RepoRoot }
        'create' { if ($argsList.Count -lt 2) { Write-Output 'Usage: contain target create <name> [options]'; return 1 }; return Invoke-ContainTargetCreate -RepoRoot $RepoRoot -Action 'create' -Name $argsList[1] -OptionArgs @($argsList | Select-Object -Skip 2) }
        'adopt' { if ($argsList.Count -lt 2) { Write-Output 'Usage: contain target adopt <name> --engine <engine> --source <native-id> [options]'; return 1 }; return Invoke-ContainTargetCreate -RepoRoot $RepoRoot -Action 'adopt' -Name $argsList[1] -OptionArgs @($argsList | Select-Object -Skip 2) }
        'status' { if ($argsList.Count -lt 2) { Write-Output 'Usage: contain target status <name>'; return 1 }; return Invoke-ContainTargetStatus -RepoRoot $RepoRoot -Name $argsList[1] }
        'check' { if ($argsList.Count -lt 2) { Write-Output 'Usage: contain target check <name>'; return 1 }; return Invoke-ContainTargetCheck -RepoRoot $RepoRoot -Name $argsList[1] }
        { $_ -in @('quarantine', 'release', 'retire', 'detach') } {
            if ($argsList.Count -lt 2) { Write-Output "Usage: contain target $action <name>"; return 1 }
            return Invoke-ContainTargetStateAction -RepoRoot $RepoRoot -Action $action -Name $argsList[1] -StateArgs @($argsList | Select-Object -Skip 2)
        }
        'help' {
            Write-Output 'Usage: contain target <create|adopt|list|status|check|quarantine|release|detach|retire> [args]'
            return 0
        }
        default { Write-Output "contain target: unknown action '$action'"; return 1 }
    }
}

Register-Command -Command 'target' -PluginName 'target' -Handler 'Invoke-ContainTarget' `
    -Path 'lib-win/Contain.Plugins/Target.psm1' -ParallelSafe $false -MutatesState $true `
    -Description 'Manage immutable logical target identities and mutable state'

Register-Plugin -PluginName 'target' -PluginType 'command' -Commands @('target') `
    -Path 'lib-win/Contain.Plugins/Target.psm1' -Handler 'Invoke-ContainTarget' `
    -ParallelSafe $false -MutatesState $true -Description 'Logical target registry plugin'

Export-ModuleMember -Function Invoke-ContainTarget, Invoke-ContainTargetList, `
    Invoke-ContainTargetStatus, Invoke-ContainTargetCheck
