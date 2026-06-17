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
        if ($LASTEXITCODE -ne 0 -and -not $raw) {
            $result.Detail = 'wsl.exe found but returned no distros'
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
        $result.Detail = "wsl.exe probe failed: $_"
    }

    return $result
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
    param([string]$Target, [hashtable]$Config)

    $probe = Test-WslAvailable
    if (-not $probe.Available) {
        Write-Output "contain: WSL unavailable: $($probe.Detail)"
        return 1
    }

    $distro = $probe.Distros | Where-Object { $_.Name -eq $Target } | Select-Object -First 1
    if (-not $distro) {
        Write-Output "contain: distro '$Target' not found."
        Write-Output "  Run 'contain list' to see available distros."
        return 1
    }

    Write-Output "contain status (wsl)"
    Write-Output ''
    Write-Output ("  Workload: $Target")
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
    param([string]$Target, [hashtable]$Config)

    Write-Output "contain start (wsl): starting '$Target'..."

    try {
        & wsl.exe -d $Target -- true 2>&1 | Out-Null
        if ($LASTEXITCODE -ne 0) {
            # Some distros may not have 'true'; try a shell exit
            & wsl.exe -d $Target -- sh -c 'exit 0' 2>&1 | Out-Null
        }
        Write-Output "  ok: '$Target' started."
        return 0
    }
    catch {
        Write-Output "  error: $_"
        return 1
    }
}

# ---------------------------------------------------------------------------
# Public: Invoke-WslStop
# ---------------------------------------------------------------------------
function Invoke-WslStop {
    param([string]$Target, [hashtable]$Config)

    Write-Output "contain stop (wsl): stopping '$Target'..."

    try {
        & wsl.exe --terminate $Target 2>&1
        if ($LASTEXITCODE -eq 0) {
            Write-Output "  ok: '$Target' terminated."
            return 0
        } else {
            Write-Output "  warn: wsl --terminate returned exit code $LASTEXITCODE"
            return 1
        }
    }
    catch {
        Write-Output "  error: $_"
        return 1
    }
}

# ---------------------------------------------------------------------------
# Public: Invoke-WslEnter
# ---------------------------------------------------------------------------
function Invoke-WslEnter {
    param([string]$Target, [string[]]$Command = @(), [hashtable]$Config)

    if ($Command -and $Command.Count -gt 0) {
        Write-Output "contain enter (wsl): running command in '$Target'..."
        & wsl.exe -d $Target -- @Command
        return $LASTEXITCODE
    }

    Write-Output "contain enter (wsl): opening shell in '$Target'..."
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
