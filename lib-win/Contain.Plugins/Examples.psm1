<#
.SYNOPSIS
    Print cumulative ordered example sets from the committed documentation.
#>

Set-StrictMode -Version Latest

$script:ContainExampleSets = @(
    @{ Id = '01'; Layer = 'host/bootstrap'; Status = 'RUNNABLE' },
    @{ Id = '02'; Layer = 'inventory'; Status = 'RUNNABLE' },
    @{ Id = '03'; Layer = 'existing workload lifecycle'; Status = 'RUNNABLE/PARTIAL' },
    @{ Id = '04'; Layer = 'source + realization'; Status = 'RUNNABLE WSL' },
    @{ Id = '05'; Layer = 'consented discovery'; Status = 'RUNNABLE' },
    @{ Id = '06'; Layer = 'logical identity'; Status = 'RUNNABLE' },
    @{ Id = '07'; Layer = 'trust + integrity'; Status = 'RUNNABLE' },
    @{ Id = '08'; Layer = 'artifacts + telemetry'; Status = 'PARTIAL' },
    @{ Id = '09'; Layer = 'full single-target run'; Status = 'RUNNABLE/PARTIAL' },
    @{ Id = '10'; Layer = 'encapsulation levels 0-5'; Status = 'MIXED' },
    @{ Id = '11'; Layer = 'many-in-one dev box'; Status = 'PARTIAL' },
    @{ Id = '12'; Layer = 'many-into-one dev system'; Status = 'PARTIAL' },
    @{ Id = '13'; Layer = 'parallel dual topology'; Status = 'PARTIAL/ARCHITECTURE' }
)

function Write-ContainExamplesIndex {
    Write-Output 'contain cumulative ordered example sets'
    Write-Output ''
    Write-Output ('  {0,-5} {1,-32} {2}' -f 'set', 'added layer', 'status')
    Write-Output ('  {0,-5} {1,-32} {2}' -f ('-' * 5), ('-' * 32), ('-' * 24))
    foreach ($set in $script:ContainExampleSets) {
        Write-Output ('  {0,-5} {1,-32} {2}' -f $set.Id, $set.Layer, $set.Status)
    }
    Write-Output ''
    Write-Output '  contain examples <1-13> [--verbose]'
    Write-Output '  contain examples levels --verbose     # Set 10'
    Write-Output '  contain examples devbox --verbose     # Set 13'
    Write-Output '  contain examples inventory --verbose  # exhaustive command appendix'
    Write-Output '  contain examples request --verbose    # request-order handoff protocol'
    Write-Output '  contain examples all --verbose        # entire catalog'
}

function Get-ContainExamplesDocumentPath {
    param([string]$RepoRoot)
    return Join-Path (Join-Path (Join-Path $RepoRoot 'docs') 'examples') 'ordered-sets.md'
}

function Write-ContainExamplesRange {
    param(
        [string[]]$Lines,
        [string]$StartMarker,
        [string]$NextMarkerPrefix
    )

    $start = [Array]::IndexOf($Lines, $StartMarker)
    if ($start -lt 0) { throw "example marker not found: $StartMarker" }
    $end = $Lines.Count
    for ($i = $start + 1; $i -lt $Lines.Count; $i++) {
        if ($Lines[$i].StartsWith($NextMarkerPrefix)) { $end = $i; break }
    }
    for ($i = $start + 1; $i -lt $end; $i++) { Write-Output $Lines[$i] }
}

function Write-ContainExamplesHeadingRange {
    param([string[]]$Lines, [string]$Heading, [string]$NextHeadingPrefix = '## ')
    $start = [Array]::IndexOf($Lines, $Heading)
    if ($start -lt 0) { throw "example heading not found: $Heading" }
    $end = $Lines.Count
    for ($i = $start + 1; $i -lt $Lines.Count; $i++) {
        if ($Lines[$i].StartsWith($NextHeadingPrefix)) { $end = $i; break }
    }
    for ($i = $start; $i -lt $end; $i++) { Write-Output $Lines[$i] }
}

function Invoke-ContainExamples {
    param(
        [string]$RepoRoot,
        [hashtable]$Config,
        [string[]]$CommandArgs = @()
    )

    $selector = ''
    $verbose = $false
    foreach ($argument in @($CommandArgs)) {
        if (-not $argument) { continue }
        switch ($argument) {
            '--verbose' { $verbose = $true }
            '-v' { $verbose = $true }
            default {
                if ($selector) {
                    Write-Output "contain examples: unexpected argument '$argument'"
                    return 1
                }
                $selector = $argument.ToLowerInvariant()
            }
        }
    }

    if (-not $selector -or $selector -in @('list', 'index')) {
        Write-ContainExamplesIndex
        return 0
    }
    if ($selector -in @('help', '-h', '--help')) {
        Write-ContainExamplesIndex
        return 0
    }

    $path = Get-ContainExamplesDocumentPath -RepoRoot $RepoRoot
    if (-not (Test-Path -LiteralPath $path)) {
        Write-Output "contain examples: documentation not found: $path"
        return 1
    }
    $lines = @(Get-Content -LiteralPath $path)

    try {
        if ($selector -in @('request', 'handoff', 'prompt')) {
            $requestPath = Join-Path (Split-Path -Parent $path) 'request-order.md'
            if (-not (Test-Path -LiteralPath $requestPath)) { throw "request protocol not found: $requestPath" }
            foreach ($line in Get-Content -LiteralPath $requestPath) { Write-Output $line }
            return 0
        }

        if ($selector -in @('all', 'full', 'ordered')) {
            if (-not $verbose) {
                Write-ContainExamplesIndex
                Write-Output ''
                Write-Output "Use 'contain examples all --verbose' to print the full catalog."
                return 0
            }
            foreach ($line in $lines) { Write-Output $line }
            return 0
        }

        if ($selector -in @('inventory', 'commands')) {
            Write-ContainExamplesHeadingRange -Lines $lines -Heading '## Exhaustive current command inventory'
            return 0
        }

        if ($selector -eq 'levels') { $selector = '10' }
        if ($selector -in @('devbox', 'parallel')) { $selector = '13' }
        if ($selector -notmatch '^\d{1,2}$' -or [int]$selector -lt 1 -or [int]$selector -gt 13) {
            Write-Output "contain examples: unknown set '$selector'"
            Write-Output "Run 'contain examples' for the ordered index."
            return 1
        }

        $maximumSet = [int]$selector
        if ($verbose) {
            Write-Output 'Status: RUNNABLE means implemented; PARTIAL is incomplete; ARCHITECTURE is not callable.'
            Write-Output ''
        }
        for ($setNumber = 1; $setNumber -le $maximumSet; $setNumber++) {
            $id = $setNumber.ToString('00')
            Write-ContainExamplesRange -Lines $lines -StartMarker "<!-- SET:$id -->" -NextMarkerPrefix '<!-- SET:'
        }
        return 0
    } catch {
        Write-Output "contain examples: $($_.Exception.Message)"
        return 1
    }
}

Register-Command -Command 'examples' -PluginName 'examples' -Handler 'Invoke-ContainExamples' `
    -Path 'lib-win/Contain.Plugins/Examples.psm1' -ParallelSafe $true -MutatesState $false `
    -Description 'Print cumulative ordered command and topology examples'

Register-Plugin -PluginName 'examples' -PluginType 'command' -Commands @('examples') `
    -Path 'lib-win/Contain.Plugins/Examples.psm1' -Handler 'Invoke-ContainExamples' `
    -ParallelSafe $true -MutatesState $false `
    -Description 'Cumulative ordered example catalog'

Export-ModuleMember -Function Invoke-ContainExamples
