# contain Windows Native

contain runs natively on Windows via PowerShell 7+. No Bash, Git Bash, Cygwin, or WSL is required for the CLI itself.

## Quick start

```powershell
. .\shell\contain.ps1
contain init
```

The init prompt offers two persistent models:

```text
shell  add the inspectable lazy loader to the PowerShell profile
path   add the contain bin directory to the current user's PATH
```

After interactive setup, init separately asks whether to run breadth discovery.
Each depth-capable engine receives another independent prompt.

Preview either plan without changing the profile or PATH:

```powershell
contain init --mode shell --dry-run
contain init --mode path --dry-run
```

The direct post-clone entrypoint uses the same prompt:

```powershell
pwsh -File windows/install.ps1
```

After setup, restart the shell or reload the profile, then run:

```powershell
contain help
contain check
```

## Entrypoint

```text
bin/contain.ps1    — PowerShell 7+ entrypoint (primary)
bin/contain.cmd    — cmd.exe/PATH launcher
```

## Backends (stage 1)

| Backend | Status | Requirement |
|---------|--------|-------------|
| `wsl`    | Fully wired | WSL installed + at least one distro |
| `docker` | Detection only | Docker Desktop / docker.exe |
| `hyperv` | Detection only | Windows Pro/Enterprise with Hyper-V |
| `auto`   | Selects best | Any of the above |

## Config

Default config (committed):

```text
config/defaults/contain.windows.psd1
```

Local override (gitignored, never committed):

```text
config/local/contain.windows.local.psd1
```

Copy the example to get started:

```powershell
Copy-Item config/defaults/contain.windows.psd1 config/local/contain.windows.local.psd1
```

Then edit `config/local/contain.windows.local.psd1` with your local settings (default distro, log level, etc.).

## Environment overrides

| Variable | Values | Meaning |
|----------|--------|---------|
| `CONTAIN_WINDOWS_MECH` | `auto`, `wsl`, `docker`, `hyperv` | Force a specific backend |
| `CONTAIN_DEFAULT_BACKEND` | backend alias | Active backend alias |
| `CONTAIN_LOG_LEVEL` | `trace`, `debug`, `info`, `warn`, `error` | Log verbosity |

Precedence: CLI args > env vars > local config > default config.

## Commands

```text
help                   Print usage
version                Print version
plugins                List registered commands and plugins
init                   Verify runtime and configure shell or PATH access
discover               Run consented breadth or per-engine discovery
target                 Manage immutable logical targets and quarantine state
check                  Verify runtime readiness (backends, tools, data dirs)
list [category]        List targets, engines, snaps, plugins, or sessions
status  <target>       Show status for a workload
start   <target>       Start a workload
stop    <target>       Stop a workload
enter   <target>       Open interactive shell into a workload
snap    <target> [name]  Create snapshot/export
events  [group] [limit]  Show event stream
timing  [group] [limit]  Show timing stream
```

List categories:

```text
contain list                 Same as contain list target
contain list target          Logical contained target identities
contain list engine          Available backend adapters
contain list engine verbose
contain list engine --verbose
                             Full adapter capability matrix
contain list snap            Snapshot/export artifacts
contain list plugin          Loaded command plugins
contain list targetSession   Runtime target session records
contain list list            Available list categories
```

Native WSL targets available for adoption are enumerated separately:

```powershell
contain discover engine wsl
contain target adopt red.beam --engine wsl --source kali-linux --quarantine "unknown source"
```

The current runtime supports developer/debug command form and the first
object-form translations:

```text
contain <target>
contain <target> start
contain <target> stop
contain <target> snap
contain <target> engine wsl
```

## WSL examples

```powershell
# Set backend explicitly
$env:CONTAIN_WINDOWS_MECH = 'wsl'

pwsh -File bin/contain.ps1 list
pwsh -File bin/contain.ps1 status Ubuntu
pwsh -File bin/contain.ps1 start Ubuntu
pwsh -File bin/contain.ps1 stop Ubuntu
pwsh -File bin/contain.ps1 snap Ubuntu my-snap
pwsh -File bin/contain.ps1 enter Ubuntu
pwsh -File bin/contain.ps1 enter Ubuntu uname -s
```

## Smoke tests

Backend-free and detection smoke:

```powershell
pwsh -File tests/windows/init.ps1
pwsh -File tests/windows/discovery.ps1
pwsh -File tests/windows/smoke.ps1
```

Real WSL smoke:

```powershell
pwsh -File tests/windows/smoke-wsl.ps1
```

Mutation and artifact tiers are opt-in:

```powershell
pwsh -File tests/windows/smoke-wsl.ps1 -AllowMutation
pwsh -File tests/windows/smoke-wsl.ps1 -AllowArtifact
```

## Runtime data

The CLI writes runtime state to `data/` (gitignored, created automatically):

```text
data/events/streams/    — event TSV files
data/timing/            — timing TSV files
data/registry/windows/  — Windows command/plugin registry TSV snapshots
data/snaps/wsl/         — WSL export snapshots (.tar)
```

## Prerequisites

- PowerShell 7.0 or later (`pwsh --version`)
- (Optional) WSL with at least one distro for workload operations

## Linux entrypoint

The Linux-native entrypoint is unchanged:

```bash
bin/contain <command> [args]
```

See the top-level README for cross-platform notes.
