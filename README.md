===contain===

Unified CLI over VM and container backends. One command set — switch the backend in config.

___

## What it does

`contain` wraps Proxmox (pvesh/qm/pct), KVM/virsh, Podman, Firecracker, and Wasm behind a single consistent interface. Switch backends by changing one line in config. SSH transport is built in — run against a remote Proxmox node without changing any commands.

___

## Backends

| Backend     | Status      | Notes                                      |
|-------------|-------------|---------------------------------------------|
| virsh (KVM) | working     | Default. Needs libvirt-clients + qemu-kvm. |
| proxmox     | working     | Needs SSH key to Proxmox node.             |
| podman      | stub        | Not yet implemented.                       |
| firecracker | stub        | Not yet implemented.                       |
| wasm        | stub        | Not yet implemented.                       |

___

## Dependencies

```
# Required for virsh backend
apt install libvirt-clients qemu-kvm jq

# Required for proxmox backend (on the Proxmox node itself)
# pvesh / qm / pct ship with proxmox-ve — no separate install

# On the machine running contain (for remote proxmox)
apt install jq openssh-client
```

___

## Install

```bash
git clone <this-repo> ~/tools/contain
ln -s ~/tools/contain/bin/contain ~/.local/bin/contain
contain check
```

___

## Config

Edit `config/defaults/contain.env`:

```bash
# Use local KVM (default)
CONTAIN_DEFAULT_BACKEND="virsh"
CONTAIN_VIRSH_URI="qemu:///system"

# Use remote Proxmox node (set hostname or IP, leave empty for local)
CONTAIN_PROXMOX_HOST="ok"
CONTAIN_PROXMOX_SSH_USER="root"
CONTAIN_PROXMOX_NODE="pve"
```

For remote Proxmox through a jump proxy, add to `~/.ssh/config`:

```
Host ok
    HostName <ok-ip>
    User root

Host aes
    HostName <aes-ip>
    User root
    ProxyJump ok
```

Then `CONTAIN_PROXMOX_HOST="ok"` or `"aes"` — contain never references the jump host directly.

**Never commit real IPs or SSH keys.** Put local overrides in `config/local/contain.env.local` (gitignored).

___

## Commands

```
contain list                  List all VMs and containers
contain start  <target>       Start a VM or container
contain stop   <target>       Stop a VM or container
contain status <target>       Show status (cpu, mem, uptime)
contain enter  <target>       Open interactive console
contain snap   <target> [name] Take a snapshot
contain check                 Verify toolchain + config
contain plugins               Show registered plugins
contain events [group]        Show event log
contain timing [group]        Show timing log
```

`<target>` is a name or numeric ID. contain resolves names via a local registry cache, falling back to a live pvesh/virsh query.

___

## Demo

```bash
./demo/demo.sh
```

Read-only. Runs check + list + status. No VMs are created or destroyed.

___

## Project structure

```
bin/contain              entry point
lib/core/                plugin dispatch, registry, events, timing
lib/plugins/             one directory per command
lib/plugins/engine/      backend adapters (proxmox.sh, virsh.sh, ...)
config/defaults/         contain.env, safety.env
data/                    runtime state (gitignored, rebuilt on boot)
docs/backends.md         full VM/container taxonomy
```


___

## Windows native version

The Windows implementation lives beside the Linux Bash implementation. It does not replace `bin/contain`.

```powershell
pwsh -File bin/contain.ps1 help
pwsh -File bin/contain.ps1 version
pwsh -File bin/contain.ps1 check
```

Windows-specific files:

```text
bin/contain.ps1                  PowerShell 7+ entrypoint
bin/contain.cmd                  cmd.exe launcher
lib-win/                          PowerShell-native core, plugins, and backends
config/defaults/contain.windows.psd1
windows/README.md                 Windows usage notes
tests/windows/                    Windows smoke/Pester tests
```

Stage 1 Windows backend support is WSL-first. Docker and Hyper-V are detection stubs until later stages.
