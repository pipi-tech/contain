<#
.SYNOPSIS
    Contain.Core.Timing - write and read TSV timing streams.

Schema (operation/operations.tsv, architectural/architecture.tsv):
    operation_id<TAB>phase<TAB>command<TAB>start_iso<TAB>end_iso<TAB>duration_ms<TAB>mode<TAB>source<TAB>detail
#>

Set-StrictMode -Version Latest

$script:TimingHeader = "operation_id`tphase`tcommand`tstart_iso`tend_iso`tduration_ms`tmode`tsource`tdetail"

$script:TimingFiles = @{
    operation      = @('operation', 'operations.tsv')
    architectural  = @('architectural', 'architecture.tsv')
    workers        = @('workers', 'workers.tsv')
    summaries      = @('summaries', 'summary.tsv')
}

# ---------------------------------------------------------------------------
# Internal: resolve path for a named timing group
# ---------------------------------------------------------------------------
function Get-TimingPath {
    param([string]$RepoRoot, [string]$Group)

    $parts = $script:TimingFiles[$Group]
    if (-not $parts) { $parts = @($Group, "$Group.tsv") }
    return Join-Path $RepoRoot 'data' 'timing' $parts[0] $parts[1]
}

# ---------------------------------------------------------------------------
# Internal: ensure TSV exists with header
# ---------------------------------------------------------------------------
function Initialize-TimingFile {
    param([string]$RepoRoot, [string]$Group)

    $path = Get-TimingPath -RepoRoot $RepoRoot -Group $Group
    $dir  = Split-Path -Parent $path
    if (-not (Test-Path $dir)) {
        New-Item -ItemType Directory -Path $dir -Force | Out-Null
    }
    if (-not (Test-Path $path)) {
        [System.IO.File]::WriteAllText($path, "$script:TimingHeader`n", [System.Text.Encoding]::UTF8)
    }
}

# ---------------------------------------------------------------------------
# Public: Initialize-AllTimingFiles
# ---------------------------------------------------------------------------
function Initialize-AllTimingFiles {
    param([string]$RepoRoot)
    foreach ($g in $script:TimingFiles.Keys) {
        Initialize-TimingFile -RepoRoot $RepoRoot -Group $g
    }
}

# ---------------------------------------------------------------------------
# Public: Start-ContainTiming
#   Returns a timing context hashtable; pass to Stop-ContainTiming.
# ---------------------------------------------------------------------------
function Start-ContainTiming {
    param(
        [string]$Command,
        [string]$Phase   = 'execute',
        [string]$Mode    = 'windows',
        [string]$Source  = 'contain.ps1',
        [string]$Detail  = ''
    )

    return @{
        OperationId = [System.Guid]::NewGuid().ToString()
        Phase       = $Phase
        Command     = $Command
        StartIso    = [System.DateTime]::UtcNow.ToString('yyyy-MM-ddTHH:mm:ssZ')
        StartTicks  = [System.Diagnostics.Stopwatch]::GetTimestamp()
        Mode        = $Mode
        Source      = $Source
        Detail      = $Detail
    }
}

# ---------------------------------------------------------------------------
# Public: Stop-ContainTiming
# ---------------------------------------------------------------------------
function Stop-ContainTiming {
    param(
        [string]$RepoRoot,
        [hashtable]$Context,
        [string]$Group  = 'operation',
        [string]$Detail = ''
    )

    Initialize-TimingFile -RepoRoot $RepoRoot -Group $Group

    $endTicks    = [System.Diagnostics.Stopwatch]::GetTimestamp()
    $freq        = [System.Diagnostics.Stopwatch]::Frequency
    $durationMs  = [math]::Round(($endTicks - $Context.StartTicks) * 1000.0 / $freq, 2)
    $endIso      = [System.DateTime]::UtcNow.ToString('yyyy-MM-ddTHH:mm:ssZ')
    $det         = if ($Detail) { $Detail } else { $Context.Detail }

    $line = "$($Context.OperationId)`t$($Context.Phase)`t$($Context.Command)`t$($Context.StartIso)`t$endIso`t$durationMs`t$($Context.Mode)`t$($Context.Source)`t$det"
    $path = Get-TimingPath -RepoRoot $RepoRoot -Group $Group

    try {
        [System.IO.File]::AppendAllText($path, "$line`n", [System.Text.Encoding]::UTF8)
    } catch {
        Write-Warning "contain: could not write timing to $path : $_"
    }
}

# ---------------------------------------------------------------------------
# Public: Show-ContainTiming
# ---------------------------------------------------------------------------
function Show-ContainTiming {
    param(
        [string]$RepoRoot,
        [string]$Group = 'operation',
        [int]$Limit    = 20
    )

    Write-Output "contain timing ($Group)"
    Write-Output ''

    $path = Get-TimingPath -RepoRoot $RepoRoot -Group $Group
    if (-not (Test-Path $path)) {
        Write-Output '  (no timing records)'
        return
    }

    $lines = [System.IO.File]::ReadAllLines($path, [System.Text.Encoding]::UTF8)
    if ($lines.Count -le 1) {
        Write-Output '  (no timing records)'
        return
    }

    $data = $lines[1..($lines.Count - 1)] | Where-Object { $_ -ne '' }
    if ($Limit -gt 0 -and $data.Count -gt $Limit) {
        $data = $data[($data.Count - $Limit)..($data.Count - 1)]
    }

    $cols = $script:TimingHeader -split "`t"
    $headerLine = ($cols | ForEach-Object { $_.PadRight(20) }) -join '  '
    Write-Output "  $headerLine"
    Write-Output "  $('-' * ($headerLine.Length))"

    foreach ($row in $data) {
        $fields = $row -split "`t"
        $parts  = for ($i = 0; $i -lt $cols.Count; $i++) {
            if ($i -lt $fields.Count) { $fields[$i].PadRight(20) } else { ''.PadRight(20) }
        }
        Write-Output "  $($parts -join '  ')"
    }
}

Export-ModuleMember -Function Initialize-AllTimingFiles, Start-ContainTiming, Stop-ContainTiming, Show-ContainTiming
