# contain cumulative ordered example sets

This is the exhaustive, cumulative example catalog for contain. It is both a
documentation page and the source printed by:

```text
contain examples
contain examples 9 --verbose
contain examples request --verbose
contain examples all --verbose
```

Selecting set `N` prints Sets 01 through `N`, not only the final section. The
output therefore grows monotonically as the set number increases.

Use `docs/examples/request-order.md` or `contain examples request --verbose`
before asking another model to create or revise a scenario.

Each set contains every capability of the prior set and adds one new layer.
The notation is deliberate:

```text
S(n) = S(n-1) union {new capability layer}
```

## Execution status legend

| Status | Meaning |
|---|---|
| `RUNNABLE` | Implemented on at least one named runtime/backend and exercised by tests. |
| `PARTIAL` | Some commands run, but the complete topology or backend contract is not implemented. |
| `ARCHITECTURE` | Desired command language or topology; do not paste it expecting current success. |

The catalog uses separate example families rather than pretending every name is
part of one naming scheme:

| Example family | Values |
|---|---|
| Existing lifecycle workload | exact registered WSL name `ubuntu-linux` |
| Provisioning source | catalog/source ID `archlinux` |
| Provisioned WSL names | `arch-lab`, `arch-image`, and `arch-rootfs` |
| Logical contain identity | `top` attached explicitly to `arch-lab` |
| Snapshot | `before-toolchain` |
| Local images | `C:\images\archlinux.wsl` and `C:\images\archlinux.tar` |

Names are never parsed to determine these roles; the command position and
explicit option assign the role.

<!-- INDEX:BEGIN -->
## Ordered-set index

| Set | Added layer | Result | Status |
|---:|---|---|---|
| 01 | host/bootstrap | contain can describe and check itself | `RUNNABLE` |
| 02 | inventory | engines, targets, plugins, snaps, and sessions are enumerable | `RUNNABLE` |
| 03 | existing workload lifecycle | an existing backend-known workload can be operated | `RUNNABLE` |
| 04 | realization/source | OS source and instance name are independently provisioned | `RUNNABLE` on Windows/WSL |
| 05 | consented discovery | provider-known workloads become evidence-backed observations | `RUNNABLE` |
| 06 | logical identity | immutable target identity is attached to a provider realization | `RUNNABLE` |
| 07 | trust and integrity | quarantine, release, detach, retire, and hash checks | `RUNNABLE` |
| 08 | artifacts and telemetry | snapshots, events, and timing are added | `PARTIAL` by backend |
| 09 | full single-target run | complete provision-to-retire sequence | `RUNNABLE` on Windows/WSL except logical snap routing |
| 10 | encapsulation ladder | levels 0 through 5 are shown at full verbosity | mixed |
| 11 | many-in-one | many components share one contained dev box | `PARTIAL` |
| 12 | many-into-one | independent targets form one dev system | `PARTIAL` |
| 13 | parallel dual topology | many-in-one and many-into-one run side by side | `PARTIAL` / final architecture |
<!-- INDEX:END -->

<!-- SET:01 -->
## Set 01 — host/bootstrap

```text
S01 = {host bootstrap, self-description, readiness}
status = RUNNABLE
```

This set has no workload and performs no backend lifecycle mutation.

### PowerShell lazy-loader bootstrap

```powershell
. .\shell\contain.ps1
contain-root
contain version
contain help
contain plugins
contain check
```

### Direct PowerShell entrypoint

```powershell
pwsh -File .\bin\contain.ps1 version
pwsh -File .\bin\contain.ps1 help
pwsh -File .\bin\contain.ps1 check
```

### POSIX lazy-loader bootstrap

```bash
. ./shell/contain.sh
contain version
contain help
contain plugins
contain check
```

### Persistent setup plans

```powershell
contain init --mode shell --dry-run --yes
contain init --mode shell --yes
contain init --mode path --dry-run --yes
contain init --mode path --yes
```

`init` configures access to contain. It does not authorize engine discovery or
install a workload.

<!-- SET:02 -->
## Set 02 — inventory

```text
S02 = S01 union {inventory}
status = RUNNABLE
```

Everything in Set 01 remains valid. This layer adds read-only lists.

```powershell
contain list
contain list target
contain list targets
contain list engine
contain list engines
contain list engine verbose
contain list engine --verbose
contain list snap
contain list snaps
contain list plugin
contain list plugins
contain list targetSession
contain list targetSessions
contain list session
contain list sessions
contain list list
contain list category
contain list categories
```

Meaning:

```text
list                  logical target identities; same as list target
list engine           available engine adapters
list engine verbose   complete capability audit, including planned/missing
list snap             recorded snapshot/export artifacts
list plugin           command plugin registry
list targetSession    runtime session records
list list             valid list categories
```

<!-- SET:03 -->
## Set 03 — existing workload lifecycle, front to back

```text
S03 = S02 union {existing-workload status, start, enter, stop}
status = RUNNABLE for Windows/WSL; PARTIAL for audited Linux adapters
```

This run uses the real example name `ubuntu-linux`. It is one opaque WSL name.
The hyphen does not divide it into fields, and neither word has a role in the
contain grammar. Substitute any exact name reported by WSL discovery.

### Preconditions

```powershell
. .\shell\contain.ps1
contain check
contain discover engine wsl --yes
```

Use the discovery output to confirm that `ubuntu-linux` exists. Set 03 does not
create it; provisioning is added in Set 04.

### Complete developer/debug lifecycle

Run the following rows in order. The explanation beside each command is part of
the example, not a separate glossary.

| Step | Command | What it does | How to use the result |
|---:|---|---|---|
| 1 | `contain status ubuntu-linux` | Reads the current WSL state without starting it. | Confirm the exact workload exists and note `Stopped` or `Running`. |
| 2 | `contain start ubuntu-linux` | Starts that exact registered WSL workload. | Continue only after contain reports `started` or `already running`. |
| 3 | `contain status ubuntu-linux` | Reads state again after the mutation. | Verify the transition to `Running`; do not assume start succeeded. |
| 4 | `contain start ubuntu-linux` | Repeats start intentionally. | Confirms idempotence; expected result is `already running`. |
| 5 | `contain enter ubuntu-linux uname -a` | Runs one non-interactive command inside the workload. | Use this form for scripts, checks, and captured exit codes. |
| 6 | `contain enter ubuntu-linux` | Opens an interactive shell inside the workload. | Work normally, then type `exit` to return to PowerShell. |
| 7 | `contain status ubuntu-linux` | Checks state after leaving the shell. | Confirm whether the workload remains running before stopping it. |
| 8 | `contain stop ubuntu-linux` | Terminates the workload through the WSL adapter. | Wait for `stopped` before treating its processes as ended. |
| 9 | `contain status ubuntu-linux` | Reads the final state. | Verify the workload is actually `Stopped`. |
| 10 | `contain stop ubuntu-linux` | Repeats stop intentionally. | Confirms idempotence; expected result is `already stopped`. |

Copy/paste sequence:

```powershell
contain status ubuntu-linux
contain start ubuntu-linux
contain status ubuntu-linux
contain start ubuntu-linux
contain enter ubuntu-linux uname -a
contain enter ubuntu-linux
contain status ubuntu-linux
contain stop ubuntu-linux
contain status ubuntu-linux
contain stop ubuntu-linux
```

### Object-form equivalents

These are alternate spellings of the same operations. They are not a second VM
and do not imply a second name.

| Developer/debug form | Object form | Meaning |
|---|---|---|
| `contain status ubuntu-linux` | `contain ubuntu-linux status` | Read state. |
| `contain start ubuntu-linux` | `contain ubuntu-linux start` | Start the workload. |
| `contain enter ubuntu-linux uname -a` | `contain ubuntu-linux enter uname -a` | Run one command inside it. |
| `contain enter ubuntu-linux` | `contain ubuntu-linux enter` | Open its interactive shell. |
| `contain stop ubuntu-linux` | `contain ubuntu-linux stop` | Stop it. |
| `contain status ubuntu-linux` or enter when running | `contain ubuntu-linux` | Bare-object default behavior. |

### Linux backend equivalents

On Linux, `dev-vm` and `101` below are also opaque provider identifiers. They
are examples, not naming templates.

| Command | What it does | Status |
|---|---|---|
| `CONTAIN_DEFAULT_BACKEND=virsh contain list engine` | Shows the selected libvirt adapter in the engine inventory. | `PARTIAL` |
| `CONTAIN_DEFAULT_BACKEND=virsh contain status dev-vm` | Reads an existing libvirt VM named `dev-vm`. | `PARTIAL` |
| `CONTAIN_DEFAULT_BACKEND=virsh contain start dev-vm` | Starts that VM. | `PARTIAL` |
| `CONTAIN_DEFAULT_BACKEND=virsh contain enter dev-vm` | Attaches its console. | `PARTIAL` |
| `CONTAIN_DEFAULT_BACKEND=virsh contain stop dev-vm` | Requests graceful shutdown. | `PARTIAL` |
| `CONTAIN_DEFAULT_BACKEND=proxmox CONTAIN_PROXMOX_HOST=192.168.1.10 contain status 101` | Reads Proxmox workload ID `101` through the configured host. | `PARTIAL` |

The Linux virsh and Proxmox adapters are wired but remain partial until their
full backend contracts and smoke tiers are complete.

<!-- SET:04 -->
## Set 04 — OS source plus independently named realization

```text
S04 = S03 union {source provenance, provisioning, registered instance identity}
status = RUNNABLE on Windows/WSL
```

The first value is the OS/source identity. `--name` is the independent,
opaque WSL registration name. Contain does not parse meaning from that name.

### Catalog source

```powershell
contain setup wsl --list
contain setup wsl archlinux --name arch-lab --dry-run --yes
contain setup wsl archlinux --name arch-lab
```

### Packaged WSL image

```powershell
contain setup wsl archlinux --name arch-image `
  --from-file C:\images\archlinux.wsl `
  --dry-run --yes

contain setup wsl archlinux --name arch-image `
  --from-file C:\images\archlinux.wsl
```

### Root filesystem tar

```powershell
contain setup wsl archlinux --name arch-rootfs `
  --rootfs C:\images\archlinux.tar `
  --location C:\WSL\arch-rootfs `
  --version 2 `
  --dry-run --yes

contain setup wsl archlinux --name arch-rootfs `
  --rootfs C:\images\archlinux.tar `
  --location C:\WSL\arch-rootfs `
  --version 2
```

### Catalog download override and location

```powershell
contain setup wsl archlinux --name arch-web `
  --location C:\WSL\arch-web `
  --web-download `
  --dry-run --yes
```

Local image sources are SHA-256 hashed. Successful installs receive a setup
receipt. ISO, QCOW2, raw disk, and unrelated VM images are not WSL sources;
they require a compatible Level 3 adapter such as Hyper-V or QEMU.

<!-- SET:05 -->
## Set 05 — consented discovery and evidence

```text
S05 = S04 union {breadth consent, depth consent, persisted observations}
status = RUNNABLE
```

Setup consent and discovery consent remain separate.

```powershell
contain discover breadth --dry-run
contain discover breadth
contain discover breadth --yes

contain discover engine wsl --dry-run
contain discover engine wsl
contain discover engine wsl --yes

contain discover show
```

Linux examples use the same contract with supported depth adapters:

```bash
contain discover breadth --dry-run
contain discover breadth --yes
contain discover engine virsh --dry-run
contain discover engine virsh --yes
contain discover engine proxmox --yes
contain discover show
```

Discovery is read-only with respect to workloads. It may write observation TSV
records after consent; it may not start, enter, stop, import, export, or snap.

<!-- SET:06 -->
## Set 06 — logical target identity and attachment

```text
S06 = S05 union {immutable logical identity, provider attachment, object grammar}
status = RUNNABLE
```

The logical contain name `top` can differ from the opaque WSL name `arch-lab`.

### Empty identity first

```powershell
contain target create top.empty --dry-run --yes
contain target create top.empty --yes
contain target status top.empty
contain target check top.empty
contain target list
```

Equivalent object initialization:

```powershell
contain object.empty init --dry-run --yes
contain object.empty init --yes
contain object.empty status
contain object.empty check
```

### Adopt a discovered WSL realization

```powershell
contain discover engine wsl --yes
contain target adopt top `
  --engine wsl `
  --source arch-lab `
  --origin local `
  --trust trusted `
  --level 2 `
  --protection required `
  --attachment new `
  --yes
```

### Operate through logical identity

```powershell
contain status top
contain start top
contain enter top uname -a
contain top status
contain top start
contain top enter uname -a
contain top stop
```

The immutable attachment routes `top` to `arch-lab`; mutable state cannot
silently replace that route.

### Complete target-creation option surface

```text
--engine <engine>
--source <native-id>
--source-kind <empty|template|discovered|history|import|peer>
--origin <local|peer|remote|imported|unknown>
--trust <trusted|review-required|untrusted|unknown>
--level <non-negative-integer>
--protection <required|preferred|off>
--attachment <new|old>
--history-root <id>
--parent-node <id>
--quarantine [reason]
--yes | -y
--dry-run
```

<!-- SET:07 -->
## Set 07 — trust, quarantine, integrity, and terminal states

```text
S07 = S06 union {trust gate, integrity verification, detach, retire}
status = RUNNABLE
```

### Adopt directly into quarantine

```powershell
contain target adopt top.review `
  --engine wsl `
  --source arch-image `
  --trust review-required `
  --quarantine 'unreviewed local image' `
  --yes
```

### Inspect and release

```powershell
contain target status top.review
contain target check top.review
contain top.review release --yes
contain target quarantine top 'dependency audit required'
contain top status
contain top check
contain top release --yes
contain start top
```

### Detach without deleting immutable identity

```powershell
contain target detach top --yes
contain target status top
contain target check top
```

### Retire identity

```powershell
contain target retire top --yes
contain target status top
contain target check top
```

Quarantine blocks backend mutation and entry. Detach and retire mutate current
state but preserve the immutable trunk and its hashes.

<!-- SET:08 -->
## Set 08 — artifacts, events, and timing

```text
S08 = S07 union {snapshot/export artifacts, event streams, timing streams}
status = PARTIAL by backend; WSL export works for registered WSL names
```

### Snapshot/export

```powershell
contain snap arch-lab
contain snap arch-lab before-toolchain
contain arch-lab snap before-upgrade
contain list snap
```

Logical WSL snapshot routing is not complete; use the registered WSL name for the
current export implementation.

### Event streams

```powershell
contain events
contain events operations
contain events operations 100
contain events terminal 100
contain events passes 100
contain events warnings 100
contain events errors 100
contain events audit 100
contain events trace 100
```

### Timing streams

```powershell
contain timing
contain timing operation
contain timing operation 100
contain timing architectural 100
contain timing workers 100
contain timing summary 100
```

Group availability follows the runtime data initialized on the current OS.

<!-- SET:09 -->
## Set 09 — complete single-target run

```text
S09 = S08 union {ordered end-to-end run}
status = RUNNABLE on Windows/WSL except logical snap routing
```

This is a standalone full sequence for an Arch WSL source, opaque registered
WSL name `full-wsl`, and logical contain name `full.target`.

```powershell
# 1. Bootstrap and inspect.
. .\shell\contain.ps1
contain version
contain check
contain list engine verbose

# 2. Review and provision without conflating OS and instance identity.
contain setup wsl archlinux --name full-wsl --dry-run --yes
contain setup wsl archlinux --name full-wsl

# 3. Grant separate depth-discovery consent.
contain discover engine wsl --dry-run
contain discover engine wsl --yes
contain discover show

# 4. Review and create immutable logical identity.
contain target adopt full.target `
  --engine wsl `
  --source full-wsl `
  --origin local `
  --trust review-required `
  --level 2 `
  --protection required `
  --quarantine 'new realization awaiting review' `
  --dry-run --yes

contain target adopt full.target `
  --engine wsl `
  --source full-wsl `
  --origin local `
  --trust review-required `
  --level 2 `
  --protection required `
  --quarantine 'new realization awaiting review' `
  --yes

# 5. Verify immutable state before release.
contain target status full.target
contain target check full.target
contain full.target release --yes

# 6. Full lifecycle through logical identity.
contain full.target status
contain full.target start
contain full.target start
contain full.target enter uname -a
contain enter full.target cat /etc/os-release

# 7. Artifact through current registered-name WSL snapshot route.
contain snap full-wsl before-toolchain
contain list snap

# 8. Stop and verify.
contain full.target stop
contain full.target stop
contain full.target status
contain full.target check

# 9. Observe the run.
contain events operations 100
contain events audit 100
contain timing operation 100
contain timing architectural 100

# 10. Preserve identity while ending attachment/lifecycle.
contain full.target detach --yes
contain full.target status
contain full.target check
contain full.target retire --yes
contain full.target status
contain full.target check
```

<!-- SET:10 -->
## Set 10 — full encapsulation ladder, levels 0 through 5

```text
S10 = S09 union {containment-level intent and backend placement}
status = mixed; only commands labeled RUNNABLE should be executed as written
```

### Level 0 — process/environment

```text
boundary: language packages, environment variables, executable search path
kernel: shared with host
examples: uv, venv, conda, direnv
contain status: ARCHITECTURE; backend planned
```

```text
# ARCHITECTURE — not implemented yet
contain setup uv python-3.13 --name dev.py
contain dev.py start
contain dev.py enter
```

### Level 1 — OS process sandbox

```text
boundary: namespaces, filesystem view, seccomp/policy
kernel: shared with host
examples: bubblewrap, firejail, chroot
contain status: ARCHITECTURE; adapters planned
```

```text
# ARCHITECTURE — not implemented yet
contain setup bubblewrap archlinux --name dev.sandbox
contain dev.sandbox start
contain dev.sandbox enter
```

### Level 2 — reusable workspace/container boundary

```text
boundary: distro/container filesystem plus process namespace/runtime
kernel: backend-dependent; WSL uses the WSL2 utility VM kernel
examples: WSL, Docker, Podman, LXC
contain status: RUNNABLE for Windows/WSL; other adapters mixed
```

```powershell
contain setup wsl archlinux --name dev-wsl
contain discover engine wsl --yes
contain target adopt dev.l2 --engine wsl --source dev-wsl --trust trusted --yes
contain dev.l2 start
contain dev.l2 enter
contain dev.l2 stop
```

### Level 3 — VM/microVM boundary

```text
boundary: guest kernel and virtual machine hardware
kernel: isolated guest kernel
examples: virsh/KVM, Hyper-V, Firecracker
contain status: PARTIAL for Linux virsh; Hyper-V detection only on Windows
```

```bash
# PARTIAL — requires an existing libvirt VM.
CONTAIN_DEFAULT_BACKEND=virsh contain status dev-vm
CONTAIN_DEFAULT_BACKEND=virsh contain start dev-vm
CONTAIN_DEFAULT_BACKEND=virsh contain enter dev-vm
CONTAIN_DEFAULT_BACKEND=virsh contain snap dev-vm before-upgrade
CONTAIN_DEFAULT_BACKEND=virsh contain stop dev-vm
```

### Level 4 — pooled or remote host placement

```text
boundary: workload plus remote/pool placement and control plane
kernel: isolated according to remote workload type
examples: Proxmox, remote libvirt
contain status: PARTIAL on Linux
```

```bash
# PARTIAL — requires configured SSH/API access and an existing target.
export CONTAIN_DEFAULT_BACKEND=proxmox
export CONTAIN_PROXMOX_HOST=192.168.1.10
export CONTAIN_PROXMOX_SSH_USER=root
export CONTAIN_PROXMOX_NODE=pve
contain list engine verbose
contain status 101
contain start 101
contain enter 101
contain snap 101 before-upgrade
contain stop 101
```

### Level 5 — policy/transport overlay

```text
boundary: encrypted transport, identity policy, DNS/exposure, fleet movement
kernel: inherited from the underlying Level 2/3/4 realization
examples: future Hydra overlay
contain status: ARCHITECTURE
```

```text
# ARCHITECTURE — not implemented yet
contain dev.remote engine hydra
contain dev.remote expose --policy private
contain dev.remote move pool-west
```

### Encapsulation is cumulative, not automatically better

```text
L0 adds dependency isolation.
L1 adds process/filesystem policy.
L2 adds reusable workload/runtime boundaries.
L3 adds a guest-kernel or machine boundary.
L4 adds remote placement and pool control.
L5 adds transport and access policy over a lower-level realization.
```

<!-- SET:11 -->
## Set 11 — many-in-one dev box

```text
S11 = S10 union {component composition inside one target}
topology = many components in one containment boundary
status = PARTIAL; boundary lifecycle works, inner component orchestration is external
```

Topology:

```text
dev.monolith (one WSL target)
  +-- editor/toolchain
  +-- web frontend
  +-- API
  +-- database
  +-- test runner
```

Provision and attach the single boundary:

```powershell
contain setup wsl archlinux --name dev-monolith-wsl
contain discover engine wsl --yes
contain target adopt dev.monolith `
  --engine wsl `
  --source dev-monolith-wsl `
  --trust trusted `
  --level 2 `
  --yes
contain dev.monolith start
contain dev.monolith enter
```

Run inner commands without pretending contain owns their orchestration:

```powershell
contain enter dev.monolith uname -a
contain enter dev.monolith sh -lc 'command -v git; command -v node; command -v python; command -v psql'
contain enter dev.monolith sh -lc 'cd /workspace && ./scripts/check-all.sh'
```

Snapshot and stop the shared boundary:

```powershell
contain snap dev-monolith-wsl monolith-ready
contain dev.monolith stop
contain target check dev.monolith
```

Tradeoff:

```text
fewer targets and simpler entry
shared failure, trust, resource, and dependency boundary
inner services are not independently quarantined or stopped by contain
```

<!-- SET:12 -->
## Set 12 — many-into-one dev system

```text
S12 = S11 union {multiple independently contained targets, grouped operation}
topology = many containment boundaries assembled into one dev system
status = PARTIAL; target operations run, first-class aggregate object is planned
```

Topology:

```text
dev.stack (aggregate concept; not yet a first-class contain object)
  +-- dev.web  -> dev-web-wsl
  +-- dev.api  -> dev-api-wsl
  +-- dev.db   -> dev-db-wsl
```

Provisioning is intentionally sequential:

```powershell
contain setup wsl archlinux --name dev-web-wsl
contain setup wsl archlinux --name dev-api-wsl
contain setup wsl archlinux --name dev-db-wsl

contain discover engine wsl --yes

contain target adopt dev.web --engine wsl --source dev-web-wsl --trust trusted --yes
contain target adopt dev.api --engine wsl --source dev-api-wsl --trust trusted --yes
contain target adopt dev.db  --engine wsl --source dev-db-wsl  --trust trusted --yes
```

Parallel lifecycle after provisioning:

```powershell
$containEntrypoint = Join-Path (contain-root) 'bin\contain.ps1'
$targets = @('dev.web', 'dev.api', 'dev.db')

$targets | ForEach-Object -Parallel {
    pwsh -NoLogo -NoProfile -File $using:containEntrypoint start $_
} -ThrottleLimit 3

$targets | ForEach-Object -Parallel {
    pwsh -NoLogo -NoProfile -File $using:containEntrypoint status $_
} -ThrottleLimit 3

$targets | ForEach-Object -Parallel {
    pwsh -NoLogo -NoProfile -File $using:containEntrypoint enter $_ uname -a
} -ThrottleLimit 3
```

Ordered shutdown keeps dependencies explicit:

```powershell
contain dev.web stop
contain dev.api stop
contain dev.db stop
```

Tradeoff:

```text
independent trust, lifecycle, snapshot, and failure boundaries
more identities, routing, storage, and dependency coordination
aggregate dev.stack start/stop/status is not implemented yet
```

<!-- SET:13 -->
## Set 13 — final parallel dual-topology dev environment

```text
S13 = S12 union {parallel topology branches, complete audit surface}
status = PARTIAL now; first-class composition/aggregate identity is ARCHITECTURE
```

This final set runs both requested shapes side by side:

```text
dual.parallel
  |
  +-- branch A: many-in-one
  |     +-- dual.monolith
  |           +-- web + API + DB + tools in one boundary
  |
  +-- branch B: many-into-one
        +-- dual.web
        +-- dual.api
        +-- dual.db
```

### Phase 1 — inspect everything

```powershell
. .\shell\contain.ps1
contain version
contain check
contain plugins
contain list list
contain list engine verbose
contain examples all --verbose
```

### Phase 2 — review provisioning plans

```powershell
contain setup wsl archlinux --name dual-monolith-wsl --dry-run --yes
contain setup wsl archlinux --name dual-web-wsl      --dry-run --yes
contain setup wsl archlinux --name dual-api-wsl      --dry-run --yes
contain setup wsl archlinux --name dual-db-wsl       --dry-run --yes
```

### Phase 3 — provision sequentially

```powershell
contain setup wsl archlinux --name dual-monolith-wsl
contain setup wsl archlinux --name dual-web-wsl
contain setup wsl archlinux --name dual-api-wsl
contain setup wsl archlinux --name dual-db-wsl
```

### Phase 4 — discover once, then attach all identities

```powershell
contain discover engine wsl --yes

contain target adopt dual.monolith --engine wsl --source dual-monolith-wsl --trust trusted --yes
contain target adopt dual.web      --engine wsl --source dual-web-wsl      --trust trusted --yes
contain target adopt dual.api      --engine wsl --source dual-api-wsl      --trust trusted --yes
contain target adopt dual.db       --engine wsl --source dual-db-wsl       --trust trusted --yes

contain target check dual.monolith
contain target check dual.web
contain target check dual.api
contain target check dual.db
```

### Phase 5 — start both topology branches in parallel

```powershell
$containEntrypoint = Join-Path (contain-root) 'bin\contain.ps1'

$manyInOne = @('dual.monolith')
$manyIntoOne = @('dual.web', 'dual.api', 'dual.db')
$allTargets = $manyInOne + $manyIntoOne

$allTargets | ForEach-Object -Parallel {
    pwsh -NoLogo -NoProfile -File $using:containEntrypoint start $_
} -ThrottleLimit 4
```

### Phase 6 — full verbose verification in parallel

```powershell
$allTargets | ForEach-Object -Parallel {
    pwsh -NoLogo -NoProfile -File $using:containEntrypoint status $_
    pwsh -NoLogo -NoProfile -File $using:containEntrypoint target status $_
    pwsh -NoLogo -NoProfile -File $using:containEntrypoint target check $_
} -ThrottleLimit 4

contain list target
contain list engine verbose
contain list targetSession
contain events operations 200
contain events audit 200
contain events errors 200
contain timing operation 200
contain timing architectural 200
contain timing workers 200
```

### Phase 7 — work both shapes

```powershell
# Many-in-one boundary: one command can inspect all internal components.
contain enter dual.monolith sh -lc 'cd /workspace && ./scripts/check-all.sh'

# Many-into-one boundaries: component checks can execute concurrently.
$manyIntoOne | ForEach-Object -Parallel {
    pwsh -NoLogo -NoProfile -File $using:containEntrypoint enter $_ uname -a
} -ThrottleLimit 3
```

### Phase 8 — snapshot registered WSL realizations

```powershell
contain snap dual-monolith-wsl dual-run-ready
contain snap dual-web-wsl      dual-run-ready
contain snap dual-api-wsl      dual-run-ready
contain snap dual-db-wsl       dual-run-ready
contain list snap
```

Snapshot exports are storage-heavy and are shown sequentially intentionally.

### Phase 9 — ordered shutdown and integrity audit

```powershell
contain dual.web stop
contain dual.api stop
contain dual.db stop
contain dual.monolith stop

$allTargets | ForEach-Object -Parallel {
    pwsh -NoLogo -NoProfile -File $using:containEntrypoint target check $_
} -ThrottleLimit 4

contain events operations 200
contain timing operation 200
```

### Future first-class aggregate grammar

```text
# ARCHITECTURE — not implemented yet
contain group create dual.stack dual.web dual.api dual.db
contain group create dual.parallel dual.monolith dual.stack
contain dual.parallel start --parallel
contain dual.parallel status --verbose
contain dual.parallel snap dual-run-ready
contain dual.parallel stop --ordered
```

The current safe implementation is explicit shell-level parallelism over real
target commands. The future language should make dependency order, aggregate
identity, rollback, and partial failure first-class rather than hiding them.

## Exhaustive current command inventory

This appendix is intentionally repetitive. It is the current callable surface,
not the planned examples labeled `ARCHITECTURE` above.

### Core

```text
contain help
contain version
contain plugins
contain check
contain examples
contain examples <1-13> --verbose
contain examples request --verbose
contain examples all --verbose
contain init [--mode shell|path] [--yes] [--dry-run]
```

### Setup (Windows/WSL)

```text
contain setup wsl --list
contain setup wsl <os> --name <instance>
  [--location <path>]
  [--from-file <packaged-wsl-image>]
  [--rootfs <tar-archive> --location <path>]
  [--version <1|2>]
  [--web-download]
  [--yes|-y]
  [--dry-run]
```

### Discovery

```text
contain discover breadth [--yes|-y] [--dry-run]
contain discover engine <engine> [--yes|-y] [--dry-run]
contain discover show
```

### Logical target registry

```text
contain target create <name> [creation options]
contain target adopt <name> --engine <engine> --source <native-id> [creation options]
contain target list
contain target status <name>
contain target check <name>
contain target quarantine <name> [reason]
contain target release <name> [--yes|-y]
contain target detach <name> [--yes|-y]
contain target retire <name> [--yes|-y]
```

### Lifecycle, developer/debug form

```text
contain list [target|engine|snap|plugin|targetSession|list]
contain status <target>
contain start <target>
contain stop <target>
contain enter <target> [command [args...]]
contain snap <native-target> [name]
```

### Lifecycle, object form

```text
contain <target>
contain <target> init [creation options]
contain <target> status
contain <target> check
contain <target> start
contain <target> stop
contain <target> enter [command [args...]]
contain <target> snap [name]
contain <target> quarantine [reason]
contain <target> release [--yes|-y]
contain <target> detach [--yes|-y]
contain <target> retire [--yes|-y]
contain <target> engine [engine]
```

### Observability

```text
contain events [operations|terminal|passes|warnings|errors|audit|trace] [limit]
contain timing [operation|architectural|workers|summary] [limit]
```

### Runtime selection overrides

```text
CONTAIN_WINDOWS_MECH=auto|wsl|docker|hyperv
CONTAIN_DEFAULT_BACKEND=<backend>
CONTAIN_LOG_LEVEL=trace|debug|info|warn|error
CONTAIN_VIRSH_URI=qemu:///system
CONTAIN_PROXMOX_HOST=<host>
CONTAIN_PROXMOX_SSH_USER=<user>
CONTAIN_PROXMOX_NODE=<node>
```

## Safety boundary

```text
help/version/examples/list/status/check/show/events/timing are read-only with
respect to workloads, though runtime registries and telemetry may be initialized.

init mutates shell/profile/PATH only after consent.
setup installs/imports workloads only after consent.
discover writes observations only after its own separate consent.
target create/adopt writes immutable identity only after consent.
start/stop/enter mutate or attach to workload runtime state.
snap can create large artifacts.
quarantine/release/detach/retire mutate logical target state.
```
