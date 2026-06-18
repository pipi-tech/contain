# contain lexicon

This file defines the user-facing vocabulary. The goal is to let users work with
named environments without memorizing backend-specific commands.

## contain

The CLI and command language.

```text
contain list
contain red.beam
contain red.beam start
```

## target

A named environment the user can select.

Examples:

```text
red.beam
math.study
kali-linux
client-audit
```

A target can be backed by WSL, Docker, Podman, Proxmox, virsh, Hyper-V, or a
future transport backend.

A target owns the tree identity. Backends own engine-specific branches under
that tree.

## snap

A named environment node. A snap is not only a snapshot file. It is the user
object that carries environment identity, engine choice, template/history, and
layer state.

```text
contain red.beam snap
contain list
```

In the tree model, a snap is a leaf or recorded state under an engine branch.
The target name remains stable while snap leaves accumulate over time.

## engine

The backend adapter used to run or inspect a target.

Examples:

```text
wsl
docker
podman
proxmox
virsh
hyperv
hydra
```

Engine commands are developer/debug surface. The user-facing object is still the
target.

## containment level

The amount of isolation and placement complexity a target needs.

| Level | Name | Examples |
|---:|---|---|
| 0 | Process/environment | uv, conda, .venv, direnv |
| 1 | OS process sandbox | chroot, firejail, bubblewrap |
| 2 | Container/workspace engine | WSL, Docker, Podman, LXC |
| 3 | VM/microVM | virsh/KVM, Hyper-V, Firecracker |
| 4 | Pooled/remote host | Proxmox, remote libvirt |
| 5 | Transport/policy overlay | future Hydra, encrypted network exposure |

The user should not have to memorize the backend command for each level. contain
maps target intent to the configured engine and capability.

## recipe layer

Human-readable source of the environment.

This is the README/spec/init layer: what the environment is built from and why.

## cold layer

Data to preserve as trusted or unmodified base state.

## hot layer

Current writable data/state that the active environment uses.

## cooking layer

The active work layer while the user is inside the environment.

## concept layer

Explored paths, rejected approaches, low-gain experiments, and preserved effort
that should not be part of the active core state.

Concept space is kept because remembering effort matters, but it should not
pollute the active recipe, cold, hot, or cooking layers.

## lifecycle

The movement of a target across start, enter, work, snap, stop, archive, and
prune.

## hydra

Future transport/orchestration boundary.

Hydra may later move or expose targets over a network. contain should remain the
language and harness. Hydra should become an engine/transport adapter, not the
core command language.
