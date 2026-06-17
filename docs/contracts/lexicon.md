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

## snap

A named environment node. A snap is not only a snapshot file. It is the user
object that carries environment identity, engine choice, template/history, and
layer state.

```text
contain red.beam snap
contain list
```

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

## recipe layer

Human-readable source of the environment.

This is the README/spec/init layer: what the environment is built from and why.

## cold layer

Data to preserve as trusted or unmodified base state.

## hot layer

Current writable data/state that the active environment uses.

## cooking layer

The active work layer while the user is inside the environment.

## garbage layer

Prunable history, temporary exports, failed attempts, and discarded artifacts.

Garbage must be visible and manageable because pruning is part of lifecycle
health.

## lifecycle

The movement of a target across start, enter, work, snap, stop, archive, and
prune.

## hydra

Future transport/orchestration boundary.

Hydra may later move or expose targets over a network. contain should remain the
language and harness. Hydra should become an engine/transport adapter, not the
core command language.
