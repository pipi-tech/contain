# contain backend services reference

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
