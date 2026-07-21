<#
.SYNOPSIS
    Contain.Backends.Wsl - WSL backend (fully wired for stage 1).
#>

Set-StrictMode -Version Latest

# ---------------------------------------------------------------------------
# Availability probe
# ---------------------------------------------------------------------------
function Test-WslAvailable {
    $result = @{ Available = $false; Detail = ''; Distros = @() }

    $wslExe = Get-Command 'wsl.exe' -ErrorAction SilentlyContinue
    if (-not $wslExe) {
        $result.Detail = 'wsl.exe not found in PATH'
        return $result
    }

    try {
        $raw = & wsl.exe --list --verbose 2>&1
        if ($LASTEXITCODE -ne 0) {
            $result.Detail = 'wsl.exe is installed but its distro inventory is unavailable'
            return $result
        }
        $distros = @(Parse-WslList -Raw $raw)
        if ($distros.Count -eq 0) {
            $result.Detail = 'wsl.exe found but no distros registered'
            return $result
        }
        $result.Available = $true
        $result.Detail    = ($distros | ForEach-Object { $_.Name }) -join ', '
        $result.Distros   = $distros
    }
    catch {
        $result.Detail = 'wsl.exe probe failed'
    }

    return $result
}

function Find-WslDistro {
    param([object[]]$Distros, [string]$Target)
    return $Distros | Where-Object { $_.Name -ieq $Target } | Select-Object -First 1
}

function Write-WslTargetHeading {
    param([string]$Action, [string]$Target, [string]$DisplayTarget)
    $name = if ($DisplayTarget) { $DisplayTarget } else { $Target }
    Write-Output "contain $Action (wsl): '$name'"
    if ($DisplayTarget -and $DisplayTarget -ine $Target) {
        Write-Output "  native id: $Target"
    }
}

function Start-WslKeepalive {
    param([string]$Target)

    # WSL may stop a distro after the last Windows-side client exits even when
    # Linux daemons remain. Leave a hidden wsl.exe client attached to a
    # foreground no-op loop. Terminating the distro also terminates this client.
    $wslCommand = Get-Command 'wsl.exe' -ErrorAction SilentlyContinue | Select-Object -First 1
    if (-not $wslCommand) { return $false }
    $startInfo = [System.Diagnostics.ProcessStartInfo]::new()
    $startInfo.FileName = $wslCommand.Source
    $startInfo.UseShellExecute = $true
    $startInfo.WindowStyle = [System.Diagnostics.ProcessWindowStyle]::Hidden
    foreach ($argument in @('--distribution', $Target, '--exec', '/bin/sh', '-c', 'while :; do sleep 3600; done')) {
        [void]$startInfo.ArgumentList.Add($argument)
    }
    $process = [System.Diagnostics.Process]::Start($startInfo)
    Start-Sleep -Milliseconds 500
    return ($null -ne $process -and -not $process.HasExited)
}

# ---------------------------------------------------------------------------
# Internal: parse wsl --list --verbose output
# ---------------------------------------------------------------------------
function Parse-WslList {
    param([object[]]$Raw)

    $distros = @()
    $inData  = $false

    foreach ($line in $Raw) {
        # wsl.exe sometimes emits UTF-16 with BOM; ToString() normalises it
        $text = ($line.ToString() -replace [string][char]0, '').Trim()
        if (-not $text) { continue }

        # Skip header line(s)
        if ($text -match '^\s*NAME') { $inData = $true; continue }
        if (-not $inData) { continue }

        # Columns: [*] Name   State   Version
        # The leading '*' marks the default distro
        if ($text -match '^\*?\s*(\S+)\s+(Running|Stopped|Installing|Unregistered)\s+(\d+)') {
            $distros += @{
                Name    = $Matches[1]
                State   = $Matches[2]
                Version = $Matches[3]
                Default = $text.StartsWith('*')
            }
        }
    }

    return $distros
}

# ---------------------------------------------------------------------------
# Public: Invoke-WslList
# ---------------------------------------------------------------------------
function Invoke-WslList {
    param([hashtable]$Config)

    $probe = Test-WslAvailable
    if (-not $probe.Available) {
        Write-Output "contain list (wsl)"
        Write-Output ''
        Write-Output "  WSL unavailable: $($probe.Detail)"
        return 1
    }

    Write-Output "contain list (Windows via wsl)"
    Write-Output ''
    Write-Output ("  {0,-30} {1,-12} {2}" -f 'name', 'state', 'version')
    Write-Output ("  {0,-30} {1,-12} {2}" -f ('─' * 28), ('─' * 10), ('─' * 7))

    foreach ($d in $probe.Distros) {
        $star = if ($d.Default) { '*' } else { ' ' }
        Write-Output ("  {0}{1,-29} {2,-12} {3}" -f $star, $d.Name, $d.State, $d.Version)
    }
    Write-Output ''

    return 0
}

# ---------------------------------------------------------------------------
# Public: Invoke-WslStatus
# ---------------------------------------------------------------------------
function Invoke-WslStatus {
    param([string]$Target, [string]$DisplayTarget, [hashtable]$Config)

    $probe = Test-WslAvailable
    if (-not $probe.Available) {
        Write-Output "contain: WSL unavailable: $($probe.Detail)"
        return 1
    }

    $distro = Find-WslDistro -Distros $probe.Distros -Target $Target
    if (-not $distro) {
        Write-Output "contain: distro '$Target' not found."
        Write-Output "  Run 'contain list' to see available distros."
        return 1
    }

    Write-Output "contain status (wsl)"
    Write-Output ''
    Write-Output ("  Workload: $(if ($DisplayTarget) { $DisplayTarget } else { $Target })")
    if ($DisplayTarget -and $DisplayTarget -ine $Target) { Write-Output ("    native id: $Target") }
    Write-Output ("    mechanism: wsl")
    Write-Output ("    state:     $($distro.State)")
    Write-Output ("    version:   $($distro.Version)")
    Write-Output ''

    return 0
}

# ---------------------------------------------------------------------------
# Public: Invoke-WslStart
# ---------------------------------------------------------------------------
function Invoke-WslStart {
    param([string]$Target, [string]$DisplayTarget, [hashtable]$Config)

    $probe = Test-WslAvailable
    if (-not $probe.Available) {
        Write-Output "contain: WSL unavailable: $($probe.Detail)"
        return 1
    }
    $distro = Find-WslDistro -Distros $probe.Distros -Target $Target
    if (-not $distro) {
        Write-Output "contain: WSL distro '$Target' not found"
        Write-Output "  To create it: contain setup wsl <os> --name $Target"
        return 1
    }

    Write-WslTargetHeading -Action 'start' -Target $Target -DisplayTarget $DisplayTarget
    if ($distro.State -eq 'Running') {
        Write-Output '  status: already running'
        return 0
    }

    try {
        if (-not (Start-WslKeepalive -Target $Target)) {
            Write-Output "  status: failed"
            Write-Output "  detail: WSL could not start distro '$Target'"
            return 1
        }
        $after = Test-WslAvailable
        $afterDistro = if ($after.Available) { Find-WslDistro -Distros $after.Distros -Target $Target } else { $null }
        if (-not $afterDistro -or $afterDistro.State -ne 'Running') {
            Write-Output '  status: failed'
            Write-Output '  detail: WSL returned success but the distro is not running'
            return 1
        }
        Write-Output '  status: started'
        return 0
    }
    catch {
        Write-Output '  status: failed'
        Write-Output "  detail: WSL could not start distro '$Target'"
        return 1
    }
}

# ---------------------------------------------------------------------------
# Public: Invoke-WslStop
# ---------------------------------------------------------------------------
function Invoke-WslStop {
    param([string]$Target, [string]$DisplayTarget, [hashtable]$Config)

    $probe = Test-WslAvailable
    if (-not $probe.Available) {
        Write-Output "contain: WSL unavailable: $($probe.Detail)"
        return 1
    }
    $distro = Find-WslDistro -Distros $probe.Distros -Target $Target
    if (-not $distro) {
        Write-Output "contain: WSL distro '$Target' not found"
        return 1
    }

    Write-WslTargetHeading -Action 'stop' -Target $Target -DisplayTarget $DisplayTarget
    if ($distro.State -eq 'Stopped') {
        Write-Output '  status: already stopped'
        return 0
    }

    try {
        & wsl.exe --terminate $Target 2>&1 | Out-Null
        if ($LASTEXITCODE -ne 0) {
            Write-Output '  status: failed'
            Write-Output "  detail: WSL could not stop distro '$Target'"
            return 1
        }
        $after = Test-WslAvailable
        $afterDistro = if ($after.Available) { Find-WslDistro -Distros $after.Distros -Target $Target } else { $null }
        if (-not $afterDistro -or $afterDistro.State -ne 'Stopped') {
            Write-Output '  status: failed'
            Write-Output '  detail: WSL returned success but the distro is not stopped'
            return 1
        }
        Write-Output '  status: stopped'
        return 0
    }
    catch {
        Write-Output '  status: failed'
        Write-Output "  detail: WSL could not stop distro '$Target'"
        return 1
    }
}

# ---------------------------------------------------------------------------
# Public: Invoke-WslEnter
# ---------------------------------------------------------------------------
function Invoke-WslEnter {
    param([string]$Target, [string]$DisplayTarget, [string[]]$Command = @(), [hashtable]$Config)

    $probe = Test-WslAvailable
    if (-not $probe.Available) {
        Write-Output "contain: WSL unavailable: $($probe.Detail)"
        return 1
    }
    if (-not (Find-WslDistro -Distros $probe.Distros -Target $Target)) {
        Write-Output "contain: WSL distro '$Target' not found"
        return 1
    }

    $name = if ($DisplayTarget) { $DisplayTarget } else { $Target }

    if ($Command -and $Command.Count -gt 0) {
        Write-Output "contain enter (wsl): running command in '$name'..."
        if ($DisplayTarget -and $DisplayTarget -ine $Target) { Write-Output "  native id: $Target" }
        & wsl.exe -d $Target -- @Command
        return $LASTEXITCODE
    }

    Write-Output "contain enter (wsl): opening shell in '$name'..."
    if ($DisplayTarget -and $DisplayTarget -ine $Target) { Write-Output "  native id: $Target" }
    & wsl.exe -d $Target
    return $LASTEXITCODE
}

# ---------------------------------------------------------------------------
# Public: Invoke-WslSnap
# ---------------------------------------------------------------------------
function Invoke-WslSnap {
    param([string]$Target, [string]$SnapName, [string]$RepoRoot, [hashtable]$Config)

    if (-not $SnapName) {
        $SnapName = "snap-$([System.DateTime]::UtcNow.ToString('yyyyMMddHHmmss'))"
    }

    $snapDir  = Join-Path $RepoRoot 'data' 'snaps' 'wsl' $Target
    $snapFile = Join-Path $snapDir "$SnapName.tar"

    if (-not (Test-Path $snapDir)) {
        New-Item -ItemType Directory -Path $snapDir -Force | Out-Null
    }

    if (Test-Path $snapFile) {
        Write-Output "contain snap (wsl): '$snapFile' already exists."
        Write-Output "  Refusing to overwrite. Use a different name or remove the existing file."
        return 1
    }

    Write-Output "contain snap (wsl): exporting '$Target' to '$snapFile'..."

    try {
        & wsl.exe --export $Target $snapFile 2>&1
        if ($LASTEXITCODE -eq 0) {
            Write-Output "  ok: snapshot saved to $snapFile"
            return 0
        } else {
            Write-Output "  error: wsl --export returned exit code $LASTEXITCODE"
            if (Test-Path $snapFile) { Remove-Item $snapFile -Force }
            return 1
        }
    }
    catch {
        Write-Output "  error: $_"
        if (Test-Path $snapFile) { Remove-Item $snapFile -Force }
        return 1
    }
}

Export-ModuleMember -Function Test-WslAvailable, Invoke-WslList, Invoke-WslStatus, `
    Invoke-WslStart, Invoke-WslStop, Invoke-WslEnter, Invoke-WslSnap

Export-ModuleMember -Function *
