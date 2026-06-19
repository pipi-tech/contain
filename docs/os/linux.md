# contain BEM: Linux

This page catalogs local Linux engines and remote engine candidates. Individual
distributions may package or enable them differently.

| Engine | Level | Adapter | check | list | status | start | stop | enter | snap | events/timing | Setup class |
|---|---:|---|---|---|---|---|---|---|---|---|---|
| libvirt/virsh with KVM/QEMU | 3 | wired | partial | yes | yes | yes | yes | yes | partial | yes | Distribution packages plus service/access |
| Proxmox VE remote | 4 | wired | partial | yes | yes | yes | yes | yes | partial | yes | Existing Proxmox host plus SSH/API |
| Docker/Moby | 2 | catalog | planned | planned | planned | planned | planned | planned | planned | planned | Distribution/vendor packages |
| Podman | 2 | catalog | planned | planned | planned | planned | planned | planned | planned | planned | Distribution packages |
| containerd/nerdctl | 2 | catalog | planned | planned | planned | planned | planned | planned | planned | planned | Distribution/vendor packages |
| CRI-O | 2 | catalog | planned | planned | planned | planned | planned | planned | planned | planned | Distribution/vendor packages |
| LXC | 2 | catalog | planned | planned | planned | planned | planned | planned | planned | planned | Distribution packages |
| Incus/LXD | 2 | catalog | planned | planned | planned | planned | planned | planned | planned | planned | Distribution/vendor packages |
| systemd-nspawn | 2 | catalog | planned | planned | planned | planned | planned | planned | planned | planned | systemd tooling |
| Firecracker | 2 | catalog | planned | planned | planned | planned | planned | planned | planned | planned | KVM plus provider binary |
| Kata Containers | 2 | catalog | planned | planned | planned | planned | planned | planned | planned | planned | Runtime packages |
| gVisor/runsc | 2 | catalog | planned | planned | planned | planned | planned | planned | planned | planned | Runtime packages |
| Xen | 3 | catalog | planned | planned | planned | planned | planned | planned | planned | planned | Distribution packages and compatible host |
| VirtualBox | 3 | catalog | planned | planned | planned | planned | planned | planned | planned | planned | Distribution/vendor packages |
| VMware Workstation | 3 | catalog | planned | planned | planned | planned | planned | planned | planned | planned | Third-party installer |
| QEMU without libvirt | 3 | catalog | planned | planned | planned | planned | planned | planned | planned | planned | Distribution packages |
| Multipass | 3 | catalog | planned | planned | planned | planned | planned | planned | planned | planned | Vendor package |
| Apptainer/Singularity | 2 | catalog | planned | planned | planned | planned | planned | planned | planned | planned | Distribution/vendor packages |
| bubblewrap | 1 | catalog | planned | no | no | planned | planned | planned | no | planned | Distribution packages |
| chroot | 1 | catalog | planned | planned | planned | planned | planned | planned | partial | planned | Core/distribution tooling |
| WASI/Wasm runtime | 1 | catalog | planned | planned | planned | planned | planned | planned | planned | planned | Runtime-specific install |
| Hyper-V native | 3 | unsupported-native | no | no | no | no | no | no | no | no | Windows host required |

## Plugin parity decision

Linux lifecycle commands are already split into one plugin directory per
command:

```text
start stop status enter snap
```

This matches the Windows one-command-per-module pattern. The separate Linux
`lifecycle` plugin is only a placeholder for session timing. It is not evidence
that Linux lifecycle backend commands are bundled. Its naming and future scope
must be reviewed before parity work changes it.

## Discovery boundary

The breadth scan checks commands, sockets, services, kernel facilities, and
group/access state using read-only probes. It does not connect to every remote
URI or enumerate every workload until the user approves the relevant engine.

