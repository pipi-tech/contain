<#
.SYNOPSIS
    Contain.Core.Events - write and read TSV event streams.

Schema (operations, passes, warnings, errors, audit, trace):
    timestamp<TAB>event<TAB>command<TAB>status<TAB>detail

Schema (terminal):
    timestamp<TAB>user<TAB>pwd<TAB>command<TAB>category<TAB>exit_code<TAB>source
#>

Set-StrictMode -Version Latest

$script:EventStreams = @('operations', 'terminal', 'passes', 'warnings', 'errors', 'audit', 'trace')

$script:EventHeaders = @{
    operations = "timestamp`tevent`tcommand`tstatus`tdetail"
    passes     = "timestamp`tevent`tcommand`tstatus`tdetail"
    warnings   = "timestamp`tevent`tcommand`tstatus`tdetail"
    errors     = "timestamp`tevent`tcommand`tstatus`tdetail"
    audit      = "timestamp`tevent`tcommand`tstatus`tdetail"
    trace      = "timestamp`tevent`tcommand`tstatus`tdetail"
    terminal   = "timestamp`tuser`tpwd`tcommand`tcategory`texit_code`tsource"
}

# ---------------------------------------------------------------------------
# Internal: resolve path for a named stream
# ---------------------------------------------------------------------------
function Get-EventStreamPath {
    param([string]$RepoRoot, [string]$Stream)
    return Join-Path $RepoRoot 'data' 'events' 'streams' "$Stream.tsv"
}

# ---------------------------------------------------------------------------
# Internal: ensure TSV file exists with correct header
# ---------------------------------------------------------------------------
function Initialize-EventStream {
    param([string]$RepoRoot, [string]$Stream)

    $path = Get-EventStreamPath -RepoRoot $RepoRoot -Stream $Stream
    if (-not (Test-Path $path)) {
        $header = $script:EventHeaders[$Stream]
        if (-not $header) { $header = "timestamp`tevent`tcommand`tstatus`tdetail" }
        [System.IO.File]::WriteAllText($path, "$header`n", [System.Text.Encoding]::UTF8)
    }
}

# ---------------------------------------------------------------------------
# Public: Initialize-AllEventStreams
# ---------------------------------------------------------------------------
function Initialize-AllEventStreams {
    param([string]$RepoRoot)
    foreach ($s in $script:EventStreams) {
        Initialize-EventStream -RepoRoot $RepoRoot -Stream $s
    }
}

# ---------------------------------------------------------------------------
# Public: Write-ContainEvent
# ---------------------------------------------------------------------------
function Write-ContainEvent {
    param(
        [string]$RepoRoot,
        [string]$Stream   = 'operations',
        [string]$Event    = '',
        [string]$Command  = '',
        [string]$Status   = 'ok',
        [string]$Detail   = ''
    )

    Initialize-EventStream -RepoRoot $RepoRoot -Stream $Stream

    $ts   = [System.DateTime]::UtcNow.ToString('yyyy-MM-ddTHH:mm:ssZ')
    $line = "$ts`t$Event`t$Command`t$Status`t$Detail"
    $path = Get-EventStreamPath -RepoRoot $RepoRoot -Stream $Stream

    try {
        [System.IO.File]::AppendAllText($path, "$line`n", [System.Text.Encoding]::UTF8)
    } catch {
        Write-Warning "contain: could not write event to $path : $_"
    }
}

# ---------------------------------------------------------------------------
# Public: Read-ContainEvents
# ---------------------------------------------------------------------------
function Read-ContainEvents {
    param(
        [string]$RepoRoot,
        [string]$Stream = 'operations',
        [int]$Limit     = 20
    )

    $path = Get-EventStreamPath -RepoRoot $RepoRoot -Stream $Stream
    if (-not (Test-Path $path)) {
        return @()
    }

    $lines = [System.IO.File]::ReadAllLines($path, [System.Text.Encoding]::UTF8)
    # skip header line
    if ($lines.Count -le 1) { return @() }
    $data = $lines[1..($lines.Count - 1)] | Where-Object { $_ -ne '' }
    if ($Limit -gt 0 -and $data.Count -gt $Limit) {
        $data = $data[($data.Count - $Limit)..($data.Count - 1)]
    }
    return $data
}

# ---------------------------------------------------------------------------
# Public: Show-ContainEvents
# ---------------------------------------------------------------------------
function Show-ContainEvents {
    param(
        [string]$RepoRoot,
        [string]$Stream = 'operations',
        [int]$Limit     = 20
    )

    Write-Output "contain events ($Stream)"
    Write-Output ''

    $rows = Read-ContainEvents -RepoRoot $RepoRoot -Stream $Stream -Limit $Limit
    if ($rows.Count -eq 0) {
        Write-Output '  (no events recorded)'
        return
    }

    $header = $script:EventHeaders[$Stream]
    if (-not $header) { $header = "timestamp`tevent`tcommand`tstatus`tdetail" }
    $cols = $header -split "`t"

    # Print column headers
    $headerLine = ($cols | ForEach-Object { $_.PadRight(20) }) -join '  '
    Write-Output "  $headerLine"
    Write-Output "  $('-' * ($headerLine.Length))"

    foreach ($row in $rows) {
        $fields = $row -split "`t"
        $parts  = for ($i = 0; $i -lt $cols.Count; $i++) {
            if ($i -lt $fields.Count) { $fields[$i].PadRight(20) } else { ''.PadRight(20) }
        }
        Write-Output "  $($parts -join '  ')"
    }
}

Export-ModuleMember -Function Initialize-AllEventStreams, Write-ContainEvent, Read-ContainEvents, Show-ContainEvents
