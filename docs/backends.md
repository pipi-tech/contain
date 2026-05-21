===backends===

# contain — Backend Services Reference

Source: CLAUDE.md taxonomy. Use this when building or prioritizing engine files.

___

## Layer 1 — OS-Level (System & Process Isolation)

### Container Engines (high-level CLIs)

| Backend        | CLI          | Engine file              | Status     |
|----------------|--------------|--------------------------|------------|
| Podman         | podman       | engine/podman.sh         | stub       |
| LXD / LXC      | lxc / lxd    | engine/lxc.sh            | missing    |
| Docker         | docker       | engine/docker.sh         | skip — podman covers it |
| systemd-nspawn | systemd-nspawn | engine/nspawn.sh       | future     |
| Buildah        | buildah      | engine/buildah.sh        | future     |

### Low-Level OCI Runtimes (OCI-Spec Mutator pattern)

| Backend | Language | Engine file         | Status  |
|---------|----------|---------------------|---------|
| runc    | Go       | engine/runc.sh      | future  |
| crun    | C        | engine/crun.sh      | future  |
| youki   | Rust     | engine/youki.sh     | future  |

### Legacy / OS-Native

| Backend        | Notes                          | Status  |
|----------------|--------------------------------|---------|
| chroot         | process root isolation only    | future  |
| FreeBSD Jails  | non-Linux, skip for now        | skip    |
| Solaris Zones  | non-Linux, skip for now        | skip    |

___

## Layer 2 — MicroVM & Sandboxed Containers

| Backend          | Notes                                       | Engine file              | Status  |
|------------------|---------------------------------------------|--------------------------|---------|
| Firecracker      | AWS KVM microVMs, Rust, serverless-origin   | engine/firecracker.sh    | stub    |
| Kata Containers  | VM isolation per container pod              | engine/kata.sh           | future  |
| gVisor           | user-space kernel proxy (Google)            | engine/gvisor.sh         | future  |
| Cloud Hypervisor | KVM, cloud-native, Rust                     | engine/cloud-hv.sh       | future  |
| Sysbox           | nested workloads (docker-in-docker, k8s)    | engine/sysbox.sh         | future  |

___

## Layer 3 — Hardware Virtualization

### Type-1 Bare-Metal Hypervisors

| Backend     | Notes                                      | Engine file           | Status      |
|-------------|--------------------------------------------|-----------------------|-------------|
| Proxmox VE  | KVM + LXC + management UI, Machine A       | engine/proxmox.sh     | implemented |
| Xen         | cloud-grade, Qubes OS base                 | engine/xen.sh         | future      |
| VMware ESXi | proprietary, skip                          | —                     | skip        |
| Hyper-V     | Windows host only                          | engine/hyperv.sh      | future      |

### Type-2 / KVM-Backed Hypervisors

| Backend              | Notes                                          | Engine file        | Status  |
|----------------------|------------------------------------------------|--------------------|---------|
| KVM + QEMU + virsh   | already installed on pop-os (virsh: ok)        | engine/virsh.sh    | missing |
| libvirt / virt-manager | API wrapper over KVM/QEMU                   | same as virsh.sh   | missing |
| VirtualBox           | desktop use only, skip                         | —                  | skip    |

___

## Layer 4 — Language & Application Runtimes

| Backend   | Notes                                          | Engine file       | Status  |
|-----------|------------------------------------------------|-------------------|---------|
| Wasm      | WasmEdge / Wasmtime / Wasmer                   | engine/wasm.sh    | stub    |
| BEAM      | snap/conduit territory, not contain's job      | —                 | out     |
| JVM       | not contain's job                              | —                 | out     |
| Python    | not contain's job                              | —                 | out     |
| Unikernels | MirageOS, IncludeOS, OSv — future research    | engine/unikernel.sh | future |

___

## Layer 5 — Security & User-Space Hardening

| Backend          | Notes                                       | Status  |
|------------------|---------------------------------------------|---------|
| Firejail         | SUID sandbox via namespaces + seccomp       | future  |
| Bubblewrap       | Flatpak underpinning, unprivileged sandbox  | future  |
| NsJail           | Google, seccomp-bpf, network judges         | future  |
| AppArmor/SELinux | policy layer — not a backend, cross-cutting | policy  |

___

## Integration Patterns

Three ways contain talks to backends. Already decided.

```
Direct-Exec Wrapper     pvesh/qm/pct, virsh, podman run, docker run
                        → parse config → exec CLI → capture output

Socket/API Injection    /run/user/$UID/podman/podman.sock
                        /var/run/docker.sock, /var/run/lxd/unix.socket
                        → JSON payloads via curl or socat

OCI-Spec Mutator        generate config.json per OCI spec
                        → pass to runc / crun / youki via stdin/file
```

___

## Hardware → Backend Map

| Machine     | Hostname | GPU                  | Role                                   | Primary backends              |
|-------------|----------|----------------------|----------------------------------------|-------------------------------|
| aes         | aes      | AMD Pro 16GB ROCm    | dev workstation + ML node (same box)   | virsh now; Proxmox after install |
| weyw        | weyw     | GTX 1080 Ti 11GB CUDA| CUDA compute node                      | virsh/KVM via SSH             |
| ok          | ok       | GTX 1080 8GB CUDA    | jump proxy + cold storage              | SSH gateway; snap for ZFS     |

___

## Network Topology

```
internet / LAN
      │
     ok   (jump proxy + cold storage, GTX 1080)
      ├── aes   (dev workstation + ML node, AMD Pro 16GB, Proxmox after install)
      └── weyw  (CUDA compute, GTX 1080 Ti)
```

contain never needs to know about ok directly.
SSH config handles ProxyJump transparently.

~/.ssh/config (to be written when machines are networked):

```
Host ok
    HostName <ok-ip>
    User root

Host aes
    HostName <aes-ip>
    User root
    ProxyJump ok

Host weyw
    HostName <weyw-ip>
    User root
    ProxyJump ok
```

Then contain config just sets:
    CONTAIN_PROXMOX_HOST="aes"                          # SSH handles the jump
    CONTAIN_VIRSH_URI="qemu+ssh://root@weyw/system"

___

## v0 Priority Order

1. virsh (Machine B/C, already installed locally — unblock Kaggle now)
2. proxmox (Machine A, after networking)
3. podman (fill in stub)
4. firecracker (fill in stub)
5. lxc direct (if needed outside Proxmox)
6. wasm (fill in stub)
