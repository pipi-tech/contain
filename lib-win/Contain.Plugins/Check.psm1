<#
.SYNOPSIS
    Contain.Plugins.Check - 'check' command plugin.

Reports runtime readiness: core files, config, backends, required tools.
#>

Set-StrictMode -Version Latest

function Invoke-ContainCheck {
    param(
        [string]$RepoRoot,
        [hashtable]$Config,
        [string[]]$CommandArgs = @()
    )

    $overallOk = $true

    Write-Output "contain check (Windows)"
    Write-Output ''

    # ── Core ────────────────────────────────────────────────────────────────
    Write-Output 'Core:'

    # Repo root
    Write-Output ("  {0,-14} {1}" -f 'root:', $RepoRoot)

    # PowerShell version
    $psv = $PSVersionTable.PSVersion.ToString()
    Write-Output ("  {0,-14} {1}" -f 'pwsh:', $psv)

    # lib-win
    $libWin = Join-Path $RepoRoot 'lib-win'
    $libWinStatus = if (Test-Path $libWin) { 'ok' } else { 'MISSING'; $overallOk = $false }
    Write-Output ("  {0,-14} {1}" -f 'lib-win:', $libWinStatus)

    # config
    $cfgDefault = Join-Path $RepoRoot 'config' 'defaults' 'contain.windows.psd1'
    $cfgLocal   = Join-Path $RepoRoot 'config' 'local'    'contain.windows.local.psd1'
    $cfgDefaultOk = Test-Path $cfgDefault
    $cfgLocalOk   = Test-Path $cfgLocal
    $cfgStatus    = if ($cfgDefaultOk) { 'ok' } else { 'MISSING default psd1'; $overallOk = $false }
    Write-Output ("  {0,-14} {1}{2}" -f 'config:', $cfgStatus, $(if ($cfgLocalOk) { ', local override loaded' } else { '' }))

    # data dirs
    $dataRoot = Join-Path $RepoRoot 'data'
    $dataDirs = @(
        'events/streams',
        'timing/operation',
        'timing/architectural',
        'registry/windows/commands',
        'registry/windows/plugins'
    )
    $missingData = $dataDirs | Where-Object { -not (Test-Path (Join-Path $dataRoot ($_ -replace '/', [System.IO.Path]::DirectorySeparatorChar))) }
    if ($missingData) {
        Write-Output ("  {0,-14} {1}" -f 'data:', "MISSING: $($missingData -join ', ')")
        $overallOk = $false
    } else {
        Write-Output ("  {0,-14} ok" -f 'data:')
    }

    Write-Output ''

    # ── Backend mechanisms ─────────────────────────────────────────────────
    Write-Output 'Mechanisms:'

    # Backend probes are diagnostic. They must not crash `contain check`.
    # Missing or broken mechanisms should be reported as unavailable, while
    # required core/runtime checks still decide the final command exit code.
    $backendsDir = Join-Path $RepoRoot 'lib-win' 'Contain.Backends'
    $backendLoadWarnings = @()

    foreach ($be in @('Wsl', 'Docker', 'HyperV', 'Auto')) {
        $modPath = Join-Path $backendsDir "$be.psm1"

        if (-not (Test-Path $modPath)) {
            $backendLoadWarnings += "${be}: module not found at $modPath"
            continue
        }

        try {
            Import-Module $modPath -Force -DisableNameChecking -Global -ErrorAction Stop
        } catch {
            $backendLoadWarnings += "${be}: module import failed: $($_.Exception.Message)"
        }
    }

    function New-ContainProbeResult {
        param(
            [bool]$Available = $false,
            [string]$Detail = ''
        )

        return @{
            Available = $Available
            Detail    = $Detail
        }
    }

    function Invoke-ContainSafeProbe {
        param(
            [string]$FunctionName,
            [string]$MissingDetail
        )

        $cmd = Get-Command $FunctionName -ErrorAction SilentlyContinue
        if (-not $cmd) {
            return New-ContainProbeResult -Available $false -Detail $MissingDetail
        }

        try {
            $probe = & $FunctionName

            if ($null -eq $probe) {
                return New-ContainProbeResult -Available $false -Detail "$FunctionName returned no probe result"
            }

            if ($probe -is [hashtable]) {
                if (-not $probe.ContainsKey('Available')) { $probe['Available'] = $false }
                if (-not $probe.ContainsKey('Detail'))    { $probe['Detail'] = '' }
                return $probe
            }

            $availableProp = $probe.PSObject.Properties['Available']
            $detailProp    = $probe.PSObject.Properties['Detail']

            if ($availableProp) {
                $detail = if ($detailProp) { [string]$detailProp.Value } else { '' }
                return New-ContainProbeResult -Available ([bool]$availableProp.Value) -Detail $detail
            }

            return New-ContainProbeResult -Available $false -Detail "$FunctionName returned unexpected probe shape"
        } catch {
            return New-ContainProbeResult -Available $false -Detail "$FunctionName failed: $($_.Exception.Message)"
        }
    }

    $wslProbe = Invoke-ContainSafeProbe `
        -FunctionName 'Test-WslAvailable' `
        -MissingDetail 'Test-WslAvailable function not loaded'

    $dockerProbe = Invoke-ContainSafeProbe `
        -FunctionName 'Test-DockerAvailable' `
        -MissingDetail 'Test-DockerAvailable function not loaded'

    $hvProbe = Invoke-ContainSafeProbe `
        -FunctionName 'Test-HyperVAvailable' `
        -MissingDetail 'Test-HyperVAvailable function not loaded'

    $wslStatus    = if ($wslProbe['Available'])    { 'ok' } else { 'missing' }
    $dockerStatus = if ($dockerProbe['Available']) { 'ok' } else { 'missing' }
    $hvStatus     = if ($hvProbe['Available'])     { 'ok' } else { 'missing' }

    Write-Output ("  {0,-10} {1,-8} {2}" -f 'wsl:',    $wslStatus,    $wslProbe['Detail'])
    Write-Output ("  {0,-10} {1,-8} {2}" -f 'docker:', $dockerStatus, $dockerProbe['Detail'])
    Write-Output ("  {0,-10} {1,-8} {2}" -f 'hyperv:', $hvStatus,     $hvProbe['Detail'])

    foreach ($warning in $backendLoadWarnings) {
        Write-Output ("  {0,-10} {1}" -f 'warn:', $warning)
    }

    # Auto selection is diagnostic too. If selection fails, report it instead
    # of turning the whole readiness check into a crash site.
    try {
        $selected = Get-ActiveBackend -Config $Config
        $selectedStr = if ($selected) { $selected } else { 'none (no supported backend available)' }
    } catch {
        $selectedStr = "none (backend selection failed: $($_.Exception.Message))"
    }

    Write-Output ("  {0,-10} {1}" -f 'selected:', $selectedStr)

    Write-Output ''

    # ── Required tools ─────────────────────────────────────────────────────
    Write-Output 'Tools:'

    $required = $Config.Check.RequiredTools
    $optional = $Config.Check.OptionalTools

    foreach ($tool in $required) {
        $found = Get-Command $tool -ErrorAction SilentlyContinue
        if ($found) {
            Write-Output ("  {0,-14} ok" -f "${tool}:")
        } else {
            Write-Output ("  {0,-14} MISSING (required)" -f "${tool}:")
            $overallOk = $false
        }
    }

    foreach ($tool in $optional) {
        $found = Get-Command $tool -ErrorAction SilentlyContinue
        if ($found) {
            Write-Output ("  {0,-14} ok" -f "${tool}:")
        } else {
            Write-Output ("  {0,-14} not found (optional)" -f "${tool}:")
        }
    }

    Write-Output ''

    # ── Event/timing write test ────────────────────────────────────────────
    Write-Output 'Runtime writes:'
    try {
        Write-ContainEvent -RepoRoot $RepoRoot -Stream 'audit' -Event 'check' `
            -Command 'check' -Status 'ok' -Detail 'runtime write test'
        Write-Output ("  {0,-14} ok" -f 'events:')
    } catch {
        Write-Output ("  {0,-14} FAILED: $_" -f 'events:')
        $overallOk = $false
    }

    try {
        $t = Start-ContainTiming -Command 'check' -Phase 'check' -Detail 'runtime write test'
        Stop-ContainTiming -RepoRoot $RepoRoot -Context $t -Group 'operation'
        Write-Output ("  {0,-14} ok" -f 'timing:')
    } catch {
        Write-Output ("  {0,-14} FAILED: $_" -f 'timing:')
        $overallOk = $false
    }

    Write-Output ''

    # ── Result ─────────────────────────────────────────────────────────────
    Write-Output 'Result:'
    if ($overallOk) {
        Write-Output '  status:  ok'
    } else {
        Write-Output '  status:  PROBLEMS DETECTED (see above)'
    }

    # exit 0 even when optional items are missing; exit 1 only if required items missing
    return $(if ($overallOk) { 0 } else { 1 })
}

Register-Command -Command 'check' -PluginName 'check' -Handler 'Invoke-ContainCheck' `
    -Path 'lib-win/Contain.Plugins/Check.psm1' -ParallelSafe $false -MutatesState $true `
    -Description 'Verify Windows runtime readiness and required tools'

Register-Plugin -PluginName 'check' -PluginType 'command' -Commands @('check') `
    -Path 'lib-win/Contain.Plugins/Check.psm1' -Handler 'Invoke-ContainCheck' `
    -ParallelSafe $false -MutatesState $true -Description 'Check command plugin'

Export-ModuleMember -Function Invoke-ContainCheck
