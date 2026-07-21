# contain

contain is a command language and harness for container, VM, environment, and
remote backend engines.

Its job is not to replace Docker, WSL, Proxmox, Podman, virsh, uv, conda, or
future systems like Hydra. Its job is to give users one stable language for
choosing the right containment level and entering, starting, stopping, listing,
checking, and snapping named environments.

___

## Mental model

User-facing target:

```text
contain red.beam
contain red.beam start
contain red.beam stop
contain red.beam snap
contain red.beam engine wsl
```

Developer/debug form:

```text
contain list
contain status <target>
contain start <target>
contain stop <target>
contain enter <target>
contain snap <target> [name]
contain check
```

The developer/debug form and initial target object form exist on Windows and
Linux. Category-qualified engine and snapshot grammar remains a contract phase
and is documented in `docs/contracts/grammar.md`.

___

## Current backends

| Backend     | Status      | Notes                                      |
|-------------|-------------|---------------------------------------------|
| WSL         | working     | Windows-native stage 1 backend.            |
| virsh (KVM) | working     | Linux backend. Needs libvirt clients.      |
| proxmox     | working     | Needs SSH key to Proxmox node.             |
| podman      | stub        | Not yet implemented.                       |
| firecracker | stub        | Not yet implemented.                       |
| wasm        | stub        | Not yet implemented.                       |
| Docker      | detection   | Windows detection stub; command support planned. |
| Hyper-V     | detection   | Windows detection stub; command support planned. |

___

See `docs/backends.md` for the backend taxonomy and
`docs/contracts/backend-capability-matrix.md` for command capability status.
Run `contain examples all --verbose` for the exhaustive cumulative command and
topology catalog in `docs/examples/ordered-sets.md`.

## Linux quick start

```bash
git clone <this-repo> ~/tools/contain
cd ~/tools/contain
. ./shell/contain.sh
contain init
```

`contain init` verifies the runtime, then asks which persistent setup to use:

```text
shell  add the low-trust lazy loader to the shell profile
path   expose the launcher through ~/.local/bin
```

Interactive init then asks separately for breadth engine discovery and for each
depth-capable engine inspection. Setup consent never implies discovery consent.

Discovery can also be run independently:

```text
contain discover breadth --dry-run
contain discover breadth
contain discover engine <engine>
contain discover show
```

Create or adopt logical targets after discovery:

```text
contain target create study.math --yes
contain target adopt red.beam --engine wsl --source kali-linux --quarantine "unknown source" --yes
contain red.beam status
contain red.beam check
contain red.beam release --yes
contain list target
```

Logical targets use immutable UUID trunks. `attached_new` begins a history
branch; `attached_old` resumes an existing history root. Quarantined logical
targets cannot fall through to native backend commands.

___

## Windows quick start

```powershell
. .\shell\contain.ps1
contain init
```

Direct bootstrap without loading the function first:

```powershell
pwsh -File windows/install.ps1
```

Provision a named Ubuntu WSL workload, then start it:

```powershell
contain setup wsl Ubuntu --name ubuntu-linux
contain start ubuntu-linux
contain enter ubuntu-linux
```

The OS source and instance name are independent. For example, create an Arch
instance named `top` from the catalog, a packaged WSL image, or a rootfs tar:

```powershell
contain setup wsl archlinux --name top
contain setup wsl archlinux --name top --from-file C:\images\archlinux.wsl
contain setup wsl archlinux --name top --rootfs C:\images\archlinux.tar --location C:\WSL\top
```

Local images are hashed into a setup receipt. After consented discovery, that
OS and image provenance is copied into the immutable target record on adoption.

`setup` displays the provider, exact `wsl.exe` command, and destructive undo
command before asking for consent. Use `contain setup wsl --list` to see the
available distribution identifiers, or add `--dry-run` to inspect the plan.

Git Bash, Linux, macOS, or Termux:

```sh
. ./shell/contain.sh
contain check
```

___

## Config

Linux defaults:

```bash
CONTAIN_DEFAULT_BACKEND="virsh"
CONTAIN_VIRSH_URI="qemu:///system"
```

Windows defaults:

```powershell
config/defaults/contain.windows.psd1
```

Local overrides belong under `config/local/` and are gitignored.

## Commands

```
contain list [category]       List targets, engines, snaps, plugins, or sessions
contain init                  Verify runtime and configure shell or PATH access
contain discover <scope>      Run consented breadth or per-engine discovery
contain target <action>       Create, adopt, inspect, or quarantine logical targets
contain setup wsl <os>        Create a named WSL instance from catalog or image
contain examples [set]        Print cumulative command and topology examples
contain start  <target>       Start a VM or container
contain stop   <target>       Stop a VM or container
contain status <target>       Show status
contain enter  <target>       Open interactive console
contain snap   <target> [name] Take a snapshot
contain check                 Verify toolchain + config
contain plugins               Show registered plugins
contain events [group]        Show event log
contain timing [group]        Show timing log
```

List categories:

```text
contain list                 List logical contained target identities
contain list target          List logical contained target identities
contain list engine          List available backend adapters
contain list engine verbose
contain list engine --verbose
                             List full adapter capability matrix
contain list snap            List known snap artifacts
contain list plugin          List loaded plugins
contain list targetSession   List runtime target sessions
contain list list            List available list categories
```

`contain list target` lists logical contained identities. Native targets that
can be adopted are shown through `contain discover engine <engine>`.

`<target>` may be a logical contain identity or a backend-native target. On
Windows, attached WSL identities route `status`, `start`, `stop`, and `enter`
through their immutable attachment record. Use `contain target status <name>`
when registry metadata rather than live backend status is required.

“Backend-native” describes lookup through the backend; it is not a suffix or
naming convention. Names such as `ubuntu-linux` are opaque exact strings.

___

## Smoke tests

```powershell
pwsh -File tests/windows/init.ps1
pwsh -File tests/windows/discovery.ps1
pwsh -File tests/windows/targets.ps1
pwsh -File tests/windows/target-parity.ps1
pwsh -File tests/windows/smoke.ps1
pwsh -File tests/windows/smoke-wsl.ps1
```

```bash
bash tests/linux/init.sh
bash tests/linux/discovery.sh
bash tests/linux/targets.sh
bash bin/contain check
```

Smoke tiers are defined in `docs/contracts/smoke-tiers.md`.

___

## Demos

Read-only VM/container term quiz:

```powershell
pwsh -File demo/vm-terms-quiz.ps1 -Answers
```

```bash
bash demo/vm-terms-quiz.sh --answers
```

___

## Project structure

```
bin/contain              entry point
lib/core/                plugin dispatch, registry, events, timing
lib/plugins/             one directory per command
lib/plugins/engine/      backend adapters (proxmox.sh, virsh.sh, ...)
config/defaults/         contain.env, safety.env
data/                    runtime state (gitignored, rebuilt on boot)
docs/backends.md         backend taxonomy by containment level
docs/contracts/          command language, grammar, rules, smoke tiers
docs/worktrees.md        worktree workflow for parallel runtime work
```
