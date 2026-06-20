# contain phase seed

## Mission

contain provides one command language for discovering, selecting, inspecting,
starting, stopping, entering, and containing workloads across VM and container
engines.

contain owns the target and the engine realization. It does not become a
snapshot provider, package manager, or network transport.

## Current state

Working now:

```text
Windows PowerShell runtime
Linux Bash runtime
PowerShell, cmd.exe, and POSIX lazy loaders
consented shell/PATH initialization with dry-run support
Windows WSL list/status/start/stop/enter/export support
Linux virsh and Proxmox adapters
object-first target commands
category list commands
tiered Windows and real-WSL smoke tests
events, timing, and plugin registries
```

Partial or planned:

```text
Docker and Hyper-V detection without full command adapters
target registry and immutable init trunk
consented breadth/depth discovery
OS-specific backend matrices
provider setup catalog
Pth integration
portable target bundles
macOS runtime verification
```

Linux already has separate `start`, `stop`, `status`, `enter`, and `snap`
plugins. The Linux `lifecycle` plugin is a session-record placeholder, not a
bundle of backend commands. It must be reviewed separately and either renamed
to `session` or decomposed into independently useful session-record commands.

## Stable grammar

Developer form:

```text
contain list [category]
contain status <target>
contain start <target>
contain stop <target>
contain enter <target>
contain snap target <target> [name] [using <provider>]
contain snap engine <engine> [name]
```

Object form:

```text
contain <target>
contain <target> status
contain <target> start
contain <target> stop
contain <target> enter
contain <target> snap [name] [using <provider>]
contain engine <engine> snap [name]
```

Snapshot scope and snapshot provider are distinct. Ambiguous forms such as
`contain snap wsl` must not silently infer whether `wsl` is a target, engine, or
provider.

## Phase C1: Bootstrap and init

Status: implemented and tested on Windows, Git Bash, and Kali Linux.

Outcome:

```text
git clone ...
. ./shell/contain.sh              # POSIX
. .\shell\contain.ps1             # PowerShell
contain init
```

`contain init` runs core checks, explains two persistence models, asks for
consent, and applies only the selected model:

```text
shell  add the inspectable lazy-loader line to the user's shell profile
path   expose the contain launcher through the user's PATH
```

Required code:

```text
Windows init command plugin
POSIX init command plugin
idempotent Windows setup helper
idempotent POSIX setup helper
dry-run and non-interactive flags for tests
README quick starts that use the setup entrypoint
```

Tests:

```text
no profile/PATH mutation during dry-run
shell plan names the correct loader and profile
PATH plan names the correct launcher location
repeated setup is idempotent
declined consent performs no mutation
contain check runs without optional-backend exception leakage
```

Impact:

```text
adds an explicit setup mutation boundary
does not install VM/container engines
does not perform deep system discovery yet
```

Review gate: confirm prompt language, profile targets, and uninstall/reversal
instructions before adding discovery.

## Phase C2: OS backend matrices

Status: initial catalog pages created; evidence completion remains open.

Outcome: Windows, Linux, and macOS pages use the same capability schema.

Minimum columns:

```text
engine
OS
containment level
availability state
permission state
detect
list
status
start
stop
enter
snap
events/timing
install source
```

Each row must cite evidence from an adapter test or an authoritative provider
reference. Missing and permission-gated providers remain visible in developer
mode; normal mode lists only usable providers.

Review gate: approve the initial provider inventory per OS before implementing
new adapters.

## Phase C3: Consented discovery

Status: implemented on Windows and Linux with Windows WSL and Linux virsh real
runtime proof. Docker, Hyper-V, Podman, and Proxmox depth adapters require hosts
where those engines are available for final proof.

Outcome: `contain init` can build a local backend inventory without surprising
the user.

```text
breadth 0: cheap host and command/feature detection
permission gate
depth pass: inspect one approved engine
sibling pass: enumerate targets at the approved depth
repeat only when the user grants the next depth
```

Discovery records evidence and observation time. Refused access records
`permission-required`, not `missing`.

Review gate: inspect real Windows and Linux discovery records before persisting
them as the init trunk.

## Phase C4: Immutable target trunk

Status: implemented on Windows and Linux with immutable JSON trunks, SHA-256
verification, engine branches, attachment history nodes, quarantine, rebuildable
indexes, concurrent-creation locks, and cross-runtime parity proof.

Outcome: every contained target has an immutable initialization identity even
when the live target is later deleted.

The init node stores recipe, intent, engine identity, discovery evidence, and
references to retained artifacts. A full image is retained only when a provider
exists, the user authorizes it, and storage policy permits it.

Review gate: approve retention, deletion, and last-known-snapshot policy.

## Phase C5: Adapter completion

Status: in progress by adapter. Windows WSL logical-target routing, lifecycle
hardening, and real-target mutation smoke are complete. Other engines remain
separate future commits.

Implement one engine per commit. Each adapter must satisfy the shared command
contract and smoke tiers before the next adapter begins.

Priority:

```text
Windows: WSL hardening, then Hyper-V or Docker after matrix review
Linux: virsh and Proxmox audit, then Podman/Docker candidates
macOS: host/runtime proof, then Virtualization.framework/UTM/Podman candidates
```

Review gate: real-target smoke for every mutating adapter.

## Phase C6: Snap and installed hook points

contain emits typed operation requests and receives receipts. It retains target
and artifact ownership. Direct cross-project CLI coupling is temporary at most;
the final route is through Pth.

Review gate: approve the Pth envelope before enabling cross-project mutation.

## Phase C7: Portable bundle boundary

Define migration separately from snapshots. A bundle can describe data,
configuration, dependencies, checksums, source engine, and destination plan.
No claim of portability is made until import is verified on a second engine.
