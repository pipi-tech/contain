<#
.SYNOPSIS
    Consented backend provisioning for Windows.
#>

Set-StrictMode -Version Latest

function Write-ContainSetupWslUsage {
    Write-Output 'Usage: contain setup wsl <os> --name <instance> [options]'
    Write-Output '       contain setup wsl --list'
    Write-Output ''
    Write-Output 'Sources:'
    Write-Output '  catalog (default)    Install <os> from the Microsoft WSL catalog'
    Write-Output '  --from-file <path>   Install a packaged .wsl image'
    Write-Output '  --rootfs <path>      Import a rootfs tar (requires --location)'
    Write-Output ''
    Write-Output 'Options:'
    Write-Output '  --name <name>        Registered WSL instance name (defaults to <os>)'
    Write-Output '  --location <path>    Directory in which WSL stores the instance'
    Write-Output '  --web-download       Bypass Store delivery for catalog installs'
    Write-Output '  --version <1|2>      WSL version for --rootfs (default: 2)'
    Write-Output '  --yes, -y            Approve the displayed install plan'
    Write-Output '  --dry-run            Display the plan without installing'
}

function Get-ContainSetupWslOptions {
    param([string[]]$Arguments)

    $options = @{
        OsId = ''
        Name = ''
        Location = ''
        FromFile = ''
        Rootfs = ''
        Version = 2
        WebDownload = $false
        Approved = $false
        DryRun = $false
        List = $false
    }

    $argsList = @($Arguments)
    for ($i = 0; $i -lt $argsList.Count; $i++) {
        $arg = $argsList[$i]
        switch ($arg) {
            '--name' {
                if (++$i -ge $argsList.Count) { throw '--name requires a value' }
                $options.Name = $argsList[$i]
            }
            '--location' {
                if (++$i -ge $argsList.Count) { throw '--location requires a value' }
                $options.Location = $argsList[$i]
            }
            '--from-file' {
                if (++$i -ge $argsList.Count) { throw '--from-file requires a path' }
                $options.FromFile = $argsList[$i]
            }
            '--rootfs' {
                if (++$i -ge $argsList.Count) { throw '--rootfs requires a path' }
                $options.Rootfs = $argsList[$i]
            }
            '--version' {
                if (++$i -ge $argsList.Count) { throw '--version requires 1 or 2' }
                if ($argsList[$i] -notin @('1', '2')) { throw '--version requires 1 or 2' }
                $options.Version = [int]$argsList[$i]
            }
            '--web-download' { $options.WebDownload = $true }
            '--yes' { $options.Approved = $true }
            '-y' { $options.Approved = $true }
            '--dry-run' { $options.DryRun = $true }
            '--list' { $options.List = $true }
            '--help' { throw 'help-requested' }
            '-h' { throw 'help-requested' }
            default {
                if ($arg.StartsWith('-')) { throw "unknown argument: $arg" }
                if ($options.OsId) { throw "unexpected argument: $arg" }
                $options.OsId = $arg
            }
        }
    }

    if ($options.FromFile -and $options.Rootfs) {
        throw '--from-file and --rootfs are mutually exclusive'
    }
    if ($options.WebDownload -and ($options.FromFile -or $options.Rootfs)) {
        throw '--web-download is only valid for catalog installs'
    }
    if ($options.Rootfs -and -not $options.Location) {
        throw '--rootfs requires --location <directory>'
    }
    if (-not $options.Name -and $options.OsId) {
        $options.Name = $options.OsId
    }
    if ($options.Name -and $options.Name -notmatch '^[A-Za-z0-9][A-Za-z0-9._-]{0,62}$') {
        throw "invalid WSL name '$($options.Name)' (use 1-63 letters, numbers, dot, dash, or underscore)"
    }
    return $options
}

function Resolve-ContainSetupImagePath {
    param([string]$Path)
    if (-not $Path) { return '' }
    if (-not (Test-Path -LiteralPath $Path -PathType Leaf)) {
        throw "image file not found: $Path"
    }
    return (Resolve-Path -LiteralPath $Path).Path
}

function Format-ContainPowerShellArgument {
    param([string]$Value)
    if ($Value -notmatch "[\s']") { return $Value }
    return "'$($Value.Replace("'", "''"))'"
}

function Get-ContainSetupReceiptDirectory {
    param([string]$RepoRoot)
    if ($env:CONTAIN_SETUP_RECEIPT_DIR) { return $env:CONTAIN_SETUP_RECEIPT_DIR }
    return Join-Path (Join-Path (Join-Path (Join-Path (Join-Path $RepoRoot 'data') 'registry') 'windows') 'setup') 'wsl'
}

function Save-ContainWslSetupReceipt {
    param(
        [string]$RepoRoot,
        [hashtable]$Options,
        [string]$SourceKind,
        [string]$SourceRef,
        [string]$SourceDigest,
        [string[]]$WslArguments
    )

    $directory = Get-ContainSetupReceiptDirectory -RepoRoot $RepoRoot
    if (-not (Test-Path -LiteralPath $directory)) {
        New-Item -ItemType Directory -Path $directory -Force | Out-Null
    }
    $receipt = [ordered]@{
        schema = 'contain.setup-receipt.v1'
        installed_at = [DateTime]::UtcNow.ToString('o')
        engine = 'wsl'
        native_id = $Options.Name
        os_id = $Options.OsId
        source_kind = $SourceKind
        source_ref = $SourceRef
        source_digest = if ($SourceDigest) { "sha256:$SourceDigest" } else { $null }
        location = if ($Options.Location) { $Options.Location } else { $null }
        command = @('wsl.exe') + $WslArguments
    }
    $path = Join-Path $directory "$($Options.Name.ToLowerInvariant()).json"
    $json = $receipt | ConvertTo-Json -Depth 10
    [System.IO.File]::WriteAllText($path, $json + "`n", [System.Text.Encoding]::UTF8)
    return $path
}

function Get-ContainWslRegisteredNames {
    $raw = @(& wsl.exe --list --quiet 2>&1)
    if ($LASTEXITCODE -ne 0) { throw 'could not read registered WSL distributions' }
    return @($raw | ForEach-Object {
        ($_.ToString() -replace [string][char]0, '').Trim()
    } | Where-Object { $_ })
}

function Write-ContainNormalizedWslOutput {
    param([object[]]$Lines)
    foreach ($line in @($Lines)) {
        $text = ($line.ToString() -replace [string][char]0, '').TrimEnd()
        if ($text) { Write-Output "  $text" }
    }
}

function Write-ContainWslOnlineList {
    Write-Output 'contain setup wsl: distributions available from Microsoft'
    Write-Output ''
    $raw = @(& wsl.exe --list --online 2>&1)
    $exitCode = $LASTEXITCODE
    Write-ContainNormalizedWslOutput -Lines $raw
    return $exitCode
}

function Confirm-ContainWslSetup {
    param([string]$Name, [bool]$Approved)
    if ($Approved) { return $true }
    $answer = Read-Host "Install WSL distribution '$Name'? [y/N]"
    return $answer -match '^(?i:y|yes)$'
}

function Invoke-ContainSetupWsl {
    param([string]$RepoRoot, [string[]]$Arguments)

    if (-not (Get-Command 'wsl.exe' -ErrorAction SilentlyContinue)) {
        Write-Output 'contain setup wsl: wsl.exe is not available'
        Write-Output '  Enable Windows Subsystem for Linux before installing a distribution.'
        return 1
    }

    try {
        $options = Get-ContainSetupWslOptions -Arguments $Arguments
    } catch {
        if ($_.Exception.Message -eq 'help-requested') {
            Write-ContainSetupWslUsage
            return 0
        }
        Write-Output "contain setup wsl: $($_.Exception.Message)"
        Write-ContainSetupWslUsage
        return 1
    }

    if ($options.List) {
        return Write-ContainWslOnlineList
    }
    if (-not $options.OsId) {
        Write-Output 'contain setup wsl: missing required OS identifier <os>'
        Write-ContainSetupWslUsage
        return 1
    }

    try {
        $sourceKind = 'catalog'
        $sourceRef = $options.OsId
        $sourceDigest = ''
        if ($options.FromFile) {
            $sourceKind = 'wsl-package'
            $sourceRef = Resolve-ContainSetupImagePath -Path $options.FromFile
            $sourceDigest = (Get-FileHash -LiteralPath $sourceRef -Algorithm SHA256).Hash.ToLowerInvariant()
        } elseif ($options.Rootfs) {
            $sourceKind = 'rootfs'
            $sourceRef = Resolve-ContainSetupImagePath -Path $options.Rootfs
            $sourceDigest = (Get-FileHash -LiteralPath $sourceRef -Algorithm SHA256).Hash.ToLowerInvariant()
            $options.Location = [System.IO.Path]::GetFullPath($options.Location)
        }
    } catch {
        Write-Output "contain setup wsl: $($_.Exception.Message)"
        return 1
    }

    try {
        $registered = @(Get-ContainWslRegisteredNames)
    } catch {
        Write-Output "contain setup wsl: $($_.Exception.Message)"
        return 1
    }
    if ($registered | Where-Object { $_ -ieq $options.Name }) {
        Write-Output "contain setup wsl: '$($options.Name)' is already registered"
        Write-Output "  Start it with: contain start $($options.Name)"
        return 1
    }

    if ($sourceKind -eq 'rootfs') {
        $wslArguments = @('--import', $options.Name, $options.Location, $sourceRef, '--version', $options.Version.ToString())
    } else {
        $wslArguments = @('--install')
        if ($sourceKind -eq 'catalog') { $wslArguments += $options.OsId } else { $wslArguments += @('--from-file', $sourceRef) }
        $wslArguments += @('--name', $options.Name, '--no-launch')
        if ($options.Location) { $wslArguments += @('--location', $options.Location) }
        if ($options.WebDownload) { $wslArguments += '--web-download' }
    }

    Write-Output 'contain setup wsl plan'
    Write-Output ''
    Write-Output "  source type:  $sourceKind"
    Write-Output "  source:       $sourceRef"
    if ($sourceDigest) { Write-Output "  SHA-256:      sha256:$sourceDigest" }
    Write-Output "  OS:           $($options.OsId)"
    Write-Output "  instance:     $($options.Name)"
    Write-Output "  location:     $(if ($options.Location) { $options.Location } else { 'WSL default' })"
    Write-Output '  launch:       deferred'
    $displayArguments = @($wslArguments | ForEach-Object { Format-ContainPowerShellArgument $_ })
    Write-Output "  command:      wsl.exe $($displayArguments -join ' ')"
    Write-Output "  undo:         wsl.exe --unregister $($options.Name) (deletes the distro filesystem)"
    Write-Output ''

    if ($options.DryRun) {
        Write-Output '  dry-run: WSL was not changed'
        return 0
    }
    if (-not (Confirm-ContainWslSetup -Name $options.Name -Approved $options.Approved)) {
        Write-Output 'contain setup wsl cancelled.'
        return 0
    }

    Write-Output "Creating WSL instance '$($options.Name)' from '$($options.OsId)'..."
    $installOutput = @(& wsl.exe @wslArguments 2>&1)
    $installExitCode = $LASTEXITCODE
    Write-ContainNormalizedWslOutput -Lines $installOutput
    if ($installExitCode -ne 0) {
        Write-Output "contain setup wsl: install failed (wsl.exe exit $installExitCode)"
        return 1
    }

    try {
        $after = @(Get-ContainWslRegisteredNames)
    } catch {
        Write-Output "contain setup wsl: install returned success but verification failed: $($_.Exception.Message)"
        return 1
    }
    if (-not ($after | Where-Object { $_ -ieq $options.Name })) {
        Write-Output 'contain setup wsl: install returned success but the distribution is not registered'
        return 1
    }

    try {
        $receiptPath = Save-ContainWslSetupReceipt -RepoRoot $RepoRoot -Options $options `
            -SourceKind $sourceKind -SourceRef $sourceRef -SourceDigest $sourceDigest -WslArguments $wslArguments
    } catch {
        Write-Output "contain setup wsl: instance installed but provenance receipt failed: $($_.Exception.Message)"
        return 1
    }

    Write-Output ''
    Write-Output 'contain setup wsl complete'
    Write-Output "  registered: $($options.Name)"
    Write-Output "  OS:         $($options.OsId)"
    Write-Output "  provenance: $receiptPath"
    Write-Output "  start:      contain start $($options.Name)"
    Write-Output "  enter:      contain enter $($options.Name)"
    Write-Output ''
    Write-Output 'To adopt it as an immutable contain target (separate discovery consent):'
    Write-Output '  contain discover engine wsl --yes'
    Write-Output "  contain target adopt $($options.Name) --engine wsl --source $($options.Name) --trust trusted --yes"
    return 0
}

function Invoke-ContainSetup {
    param(
        [string]$RepoRoot,
        [hashtable]$Config,
        [string[]]$CommandArgs = @()
    )

    $argsList = @($CommandArgs)
    if ($argsList.Count -gt 0 -and $argsList[0] -eq 'engine') {
        $argsList = @($argsList | Select-Object -Skip 1)
    }
    if ($argsList.Count -eq 0) {
        Write-Output 'Usage: contain setup wsl <os> --name <instance> [options]'
        return 1
    }

    $engine = $argsList[0].ToLowerInvariant()
    $rest = @($argsList | Select-Object -Skip 1)
    switch ($engine) {
        'wsl' { return Invoke-ContainSetupWsl -RepoRoot $RepoRoot -Arguments $rest }
        default {
            Write-Output "contain setup: unsupported engine '$engine'"
            Write-Output '  Supported now: wsl'
            return 1
        }
    }
}

Register-Command -Command 'setup' -PluginName 'setup' -Handler 'Invoke-ContainSetup' `
    -Path 'lib-win/Contain.Plugins/Setup.psm1' -ParallelSafe $false -MutatesState $true `
    -Description 'Provision a backend workload with an explicit consented plan'

Register-Plugin -PluginName 'setup' -PluginType 'command' -Commands @('setup') `
    -Path 'lib-win/Contain.Plugins/Setup.psm1' -Handler 'Invoke-ContainSetup' `
    -ParallelSafe $false -MutatesState $true `
    -Description 'Consented backend workload provisioning'

Export-ModuleMember -Function Invoke-ContainSetup
