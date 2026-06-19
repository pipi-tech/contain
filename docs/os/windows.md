# contain BEM: Windows

This page catalogs engines that can run locally on Windows or can reasonably be
controlled from a Windows contain runtime. It does not assert that every engine
is installed.

| Engine | Level | Adapter | check | list | status | start | stop | enter | snap | events/timing | Setup class |
|---|---:|---|---|---|---|---|---|---|---|---|---|
| WSL | 2 | wired | yes | yes | yes | yes | yes | yes | partial | yes | Windows feature plus distro |
| Hyper-V | 3 | detection | detect | planned | planned | planned | planned | planned | planned | planned | Windows optional feature |
| Windows Containers/HCS | 2 | catalog | planned | planned | planned | planned | planned | planned | planned | planned | Windows optional feature |
| Windows Sandbox | 3 | catalog | planned | no | no | planned | planned | planned | no | planned | Windows optional feature |
| Docker Desktop | 2 | detection | detect | planned | planned | planned | planned | planned | planned | planned | Third-party installer/winget |
| Podman Machine/Desktop | 2 | catalog | planned | planned | planned | planned | planned | planned | planned | planned | Third-party installer/winget |
| Rancher Desktop | 2 | catalog | planned | planned | planned | planned | planned | planned | planned | planned | Third-party installer/winget |
| containerd/nerdctl | 2 | catalog | planned | planned | planned | planned | planned | planned | planned | planned | Package/manual install |
| VirtualBox | 3 | catalog | planned | planned | planned | planned | planned | planned | planned | planned | Third-party installer/winget |
| VMware Workstation | 3 | catalog | planned | planned | planned | planned | planned | planned | planned | planned | Third-party installer |
| QEMU | 3 | catalog | planned | planned | planned | planned | planned | planned | planned | planned | Package/manual install |
| Multipass | 3 | catalog | planned | planned | planned | planned | planned | planned | planned | planned | Third-party installer/winget |
| Proxmox remote | 4 | catalog | planned | planned | planned | planned | planned | planned | planned | planned | Existing remote host plus SSH/API |
| libvirt remote | 3 | catalog | planned | planned | planned | planned | planned | planned | planned | planned | Existing remote host plus SSH/API |
| Firecracker native | 2 | unsupported-native | no | no | no | no | no | no | no | no | Linux/KVM host required |

## Built-in discovery boundary

The first breadth scan may inspect command presence and Windows optional-feature
state without enumerating workloads. Feature queries that require elevation are
recorded as `permission-required` until the user grants access.

The depth scan is per engine. For WSL it may enumerate registered distros only
after the user approves WSL inspection. It does not enter a distro or inspect
its packages during engine discovery.

## Current proof

```text
PowerShell runtime smoke
real WSL list/status/start/stop/enter smoke
opt-in WSL export artifact smoke
Docker executable detection
Hyper-V module/feature detection
```

