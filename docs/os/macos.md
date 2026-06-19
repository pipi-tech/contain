# contain BEM: macOS

The macOS runtime is a planned port. Every row remains `catalog` until the CLI,
loader, adapter, and real-target tests run on supported macOS hardware.

| Engine | Level | Adapter | check | list | status | start | stop | enter | snap | events/timing | Setup class |
|---|---:|---|---|---|---|---|---|---|---|---|---|
| Apple Virtualization.framework | 3 | catalog | planned | planned | planned | planned | planned | planned | planned | planned | Built into supported macOS versions; adapter required |
| Apple Hypervisor.framework | 3 | catalog | planned | planned | planned | planned | planned | planned | planned | planned | Built-in framework; higher-level engine required |
| Docker Desktop | 2 | catalog | planned | planned | planned | planned | planned | planned | planned | planned | Third-party installer/Homebrew cask |
| Podman Machine/Desktop | 2 | catalog | planned | planned | planned | planned | planned | planned | planned | planned | Package/Homebrew installer |
| Lima | 3 | catalog | planned | planned | planned | planned | planned | planned | planned | planned | Package/Homebrew install |
| Colima | 2 | catalog | planned | planned | planned | planned | planned | planned | planned | planned | Package/Homebrew install |
| OrbStack | 2 | catalog | planned | planned | planned | planned | planned | planned | planned | planned | Third-party installer/Homebrew cask |
| Rancher Desktop | 2 | catalog | planned | planned | planned | planned | planned | planned | planned | planned | Third-party installer/Homebrew cask |
| UTM/QEMU | 3 | catalog | planned | planned | planned | planned | planned | planned | planned | planned | App/package install |
| VMware Fusion | 3 | catalog | planned | planned | planned | planned | planned | planned | planned | planned | Third-party installer |
| Parallels Desktop | 3 | catalog | planned | planned | planned | planned | planned | planned | planned | planned | Third-party installer |
| VirtualBox | 3 | catalog | planned | planned | planned | planned | planned | planned | planned | planned | Third-party installer where supported |
| Multipass | 3 | catalog | planned | planned | planned | planned | planned | planned | planned | planned | Vendor package/Homebrew cask |
| Tart | 3 | catalog | planned | planned | planned | planned | planned | planned | planned | planned | Package/Homebrew install |
| libvirt/virsh remote | 3 | catalog | planned | planned | planned | planned | planned | planned | planned | planned | Existing remote host plus SSH/API |
| Proxmox remote | 4 | catalog | planned | planned | planned | planned | planned | planned | planned | planned | Existing remote host plus SSH/API |
| Hyper-V native | 3 | unsupported-native | no | no | no | no | no | no | no | no | Windows host required |
| WSL native | 2 | unsupported-native | no | no | no | no | no | no | no | no | Windows host required |
| Firecracker native | 2 | unsupported-native | no | no | no | no | no | no | no | no | Linux/KVM host required |

## Port requirements

The current POSIX lazy loader can inform the macOS design, but the Bash entrypoint
uses Linux-oriented assumptions that require testing and possible replacement.
No macOS support claim is made until clean-host bootstrap and real-engine smoke
pass.

