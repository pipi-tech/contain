# contain backend services reference

The OS-specific Backend Engine Matrix pages are indexed in `docs/os/README.md`.
This file remains the cross-platform containment-level taxonomy.

contain aims to be a stable command language over multiple containment engines.
This file is the backend taxonomy. The command contract and user grammar live in
`docs/contracts/`.

Backends are grouped by containment level so users and developers can choose the
right amount of isolation for the job.

## Containment levels

| Level | Name | Examples | Use When |
|---:|---|---|---|
| 0 | Process/environment | uv, conda, .venv, direnv | You need dependency isolation, not OS isolation. |
| 1 | OS process isolation | chroot, bubblewrap, firejail | You need a lightweight local sandbox. |
| 2 | Container engine | Docker, Podman, LXC/LXD, WSL | You need a reusable service/workspace boundary. |
| 3 | VM/microVM | virsh/KVM, Hyper-V, Firecracker, Kata | You need kernel or machine isolation. |
| 4 | Host/pool orchestration | Proxmox, remote libvirt, future Hydra | You need pooled hardware, remote targets, or fleet placement. |
| 5 | Policy/transport overlay | encryption, DNS, network exposure, Hydra | You need distribution or access control beyond local runtime. |

contain should expose the same language across levels where the backend can
support the capability.

## Local Linux containers and runtimes

| Backend | CLI/API | Engine File | Containment Level | Status |
|---|---|---|---:|---|
| Podman | `podman` | `lib/plugins/engine/podman.sh` | 2 | stub |
| Docker | `docker` | planned | 2 | planned |
| LXC/LXD | `lxc` / LXD API | planned | 2 | planned |
| systemd-nspawn | `systemd-nspawn` | planned | 2 | future |
| Buildah | `buildah` | planned | 0/2 | future |

## Low-level OCI runtimes

| Backend | Runtime | Engine File | Containment Level | Status |
|---|---|---|---:|---|
| runc | OCI runtime | planned | 2 | future |
| crun | OCI runtime | planned | 2 | future |
| youki | OCI runtime | planned | 2 | future |

## Windows-native workloads

| Backend | CLI/API | Engine File | Containment Level | Status |
|---|---|---|---:|---|
| WSL | `wsl.exe` | `lib-win/Contain.Backends/Wsl.psm1` | 2 | implemented, real smoke |
| Docker Desktop | `docker.exe` | `lib-win/Contain.Backends/Docker.psm1` | 2 | detection only |
| Hyper-V | PowerShell Hyper-V module | `lib-win/Contain.Backends/HyperV.psm1` | 3 | detection only |

### Windows engines that may already exist

These are the first engines `contain list engine` should expose without asking
the user to install anything.

| Engine | Level | Detection | What contain can do first |
|---|---:|---|---|
| WSL | 2 | `wsl.exe --list --verbose` | List distros, status one distro, start, stop, enter, export snap. |
| Hyper-V | 3 | Hyper-V PowerShell module / `Get-VM` | Detect host capability first; list/status/start/stop after adapter wiring. |
| Windows Sandbox | 3 | Optional feature and `WindowsSandbox.exe` | Detect only at first; session-based sandbox support is future work. |
| Windows Containers feature | 2 | Optional Windows feature plus container service | Detect only at first; Docker/containerd adapter decides runtime use. |
| OpenSSH client | 4 | `ssh.exe` | Enables remote adapters later; not a VM engine by itself. |
| PowerShell 7 | 0 | `pwsh` | Runtime shell for Windows contain, not a containment backend. |
| cmd.exe / cscript.exe | 0 | present on Windows | Launcher candidates, not containment backends. |

Default user-facing behavior:

```text
contain list engine
```

shows available engines only. It should not advertise engines that are absent
unless the user asks for the audit view.

Developer/audit behavior:

```text
contain list engine verbose
```

shows available, missing, detection-only, and planned adapters.

### Windows engines that require install or feature enablement

These should be offered through a consented setup flow, not silently installed.

| Engine | Level | Install or enable source | Natural contain setup path |
|---|---:|---|---|
| WSL distro | 2 | Microsoft catalog / packaged `.wsl` image / rootfs tar | Implemented: `contain setup wsl <os> --name <instance> [options]`. |
| Docker Desktop | 2 | official installer / winget | Offer Docker adapter setup when Docker is missing and user wants OCI containers. |
| Podman Desktop / Podman Machine | 2 | official installer / winget | Offer rootless/container workflow where supported. |
| Rancher Desktop | 2 | official installer / winget | Offer Kubernetes/container workflow when requested. |
| containerd / nerdctl | 2 | package manager/manual install | Advanced OCI backend candidate. |
| VirtualBox | 3 | official installer / winget | Desktop VM adapter candidate. |
| VMware Workstation/Player | 3 | official installer | Desktop VM adapter candidate. |
| QEMU for Windows | 3 | MSYS2/chocolatey/winget/manual | Advanced VM adapter candidate. |
| Multipass | 3 | official installer / winget | Lightweight Ubuntu VM adapter candidate. |
| Lima/Colima style layers | 2/3 | package manager where supported | Mainly macOS/Linux; Windows support depends on provider. |

The setup language should be explain-first:

```text
contain setup wsl Ubuntu --name ubuntu-linux
contain setup wsl archlinux --name top --from-file C:\images\archlinux.wsl
contain setup wsl archlinux --name top --rootfs C:\images\archlinux.tar --location C:\WSL\top
contain setup engine docker
```

WSL setup implements this behavior now; other engines remain planned:

```text
show what will be installed or enabled
show who maintains the installer/source
show the command contain would run
ask for consent
run the platform installer or print copy/paste commands
run contain check
run contain list engine
```

The low-trust bootstrap remains:

```powershell
. .\shell\contain.ps1
contain check
contain list engine
```

That lets users download contain, inspect one shell loader, and expose local
VM/container powers before they choose any deeper install.

### Windows discovery flow

Discovery should be breadth-first before depth-first.

```text
1. list engines already visible on the host
2. ask before deeper scanning
3. inspect targets only for selected engines
4. offer setup paths only for engines the user wants
5. keep install commands visible and auditable
```

This keeps unknown code, downloaded projects, and risky experiments behind an
explicit containment decision instead of making the host shell the default place
where trust is spent.

## VMs, microVMs, and hypervisors

| Backend | CLI/API | Engine File | Containment Level | Status |
|---|---|---|---:|---|
| virsh/KVM | `virsh` | `lib/plugins/engine/virsh.sh` | 3 | implemented |
| Firecracker | API/CLI | `lib/plugins/engine/firecracker.sh` | 3 | stub |
| Kata Containers | OCI/VM runtime | planned | 3 | future |
| Cloud Hypervisor | API/CLI | planned | 3 | future |
| Xen | CLI/API | planned | 3 | future |

## Remote and pooled infrastructure

| Backend | CLI/API | Engine File | Containment Level | Status |
|---|---|---|---:|---|
| Proxmox VE | `pvesh`, `qm`, `pct` | `lib/plugins/engine/proxmox.sh` | 4 | implemented |
| remote libvirt | `virsh` URI | `lib/plugins/engine/virsh.sh` | 4 | implemented where libvirt is configured |
| Hydra | planned transport/orchestrator | planned | 5 | future |

## Language and portable runtimes

| Backend | CLI/API | Engine File | Containment Level | Status |
|---|---|---|---:|---|
| Wasm | Wasmtime/WasmEdge/Wasmer | `lib/plugins/engine/wasm.sh` | 0/2 | stub |
| BEAM | runtime/node boundary | none | 0 | out of current backend scope |
| JVM | runtime boundary | none | 0 | out of current backend scope |
| Python envs | uv/venv/conda | planned | 0 | future lexicon fit |

## Security and hardening tools

These can be backends at Level 1 or policy layers on top of other backends.

| Tool | Role | Status |
|---|---|---|
| Firejail | local process sandbox | future |
| Bubblewrap | unprivileged namespace sandbox | future |
| NsJail | seccomp/namespace sandbox | future |
| AppArmor/SELinux | policy layer | policy |

## Integration patterns

| Pattern | Description | Examples |
|---|---|---|
| Direct exec wrapper | contain invokes a backend CLI and normalizes output | `wsl.exe`, `virsh`, `podman`, `pvesh`, `qm`, `pct` |
| Socket/API adapter | contain talks to a daemon API | Docker socket, Podman socket, LXD socket |
| OCI-spec mutator | contain builds OCI config and passes it to a runtime | runc, crun, youki |
| Transport adapter | contain delegates placement/access to another layer | future Hydra |

## Relationship to the backend capability matrix

This file answers: "what backend families exist and what containment level do
they represent?"

`docs/contracts/backend-capability-matrix.md` answers: "which contain commands
does each backend currently satisfy?"
