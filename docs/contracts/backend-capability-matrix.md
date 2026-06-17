# backend capability matrix

This matrix tracks what each backend can do per OS and containment level.

The backend families come from `docs/backends.md`.

The x-axis is the contain command surface:

```text
Backend | OS | Level | check | list | status | start | stop | enter | snap | events/timing
```

Status values:

```text
yes       implemented and contract-tested
partial   implemented but not fully contract-tested
detect    availability probing only
planned   intended but not implemented
n/a       not meaningful on this OS
unknown   needs audit
```

## Local Linux containers and VMs

| Backend | OS | Level | check | list | status | start | stop | enter | snap | events/timing |
|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| uv/venv/conda | Linux | 0 | planned | planned | planned | planned | planned | planned | planned | yes |
| podman | Linux | 2 | partial | partial | partial | partial | partial | partial | partial | yes |
| docker | Linux | 2 | planned | planned | planned | planned | planned | planned | planned | yes |
| lxc/lxd | Linux | 2 | planned | planned | planned | planned | planned | planned | planned | yes |
| virsh/KVM | Linux | 3 | partial | partial | partial | partial | partial | partial | partial | yes |

## Windows-native workloads

| Backend | OS | Level | check | list | status | start | stop | enter | snap | events/timing |
|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| uv/venv/conda | Windows | 0 | planned | planned | planned | planned | planned | planned | planned | yes |
| wsl | Windows | 2 | yes | yes | yes | partial | partial | yes | partial | yes |
| docker | Windows | 2 | detect | planned | planned | planned | planned | planned | planned | yes |
| hyperv | Windows | 3 | detect | planned | planned | planned | planned | planned | planned | yes |

## Remote and infrastructure backends

| Backend | OS | Level | check | list | status | start | stop | enter | snap | events/timing |
|---|---|---:|---:|---:|---:|---:|---:|---:|---:|---:|
| proxmox | Linux | 4 | partial | partial | partial | partial | partial | partial | partial | yes |
| proxmox | Windows | 4 | planned | planned | planned | planned | planned | planned | planned | yes |
| remote libvirt | Linux | 4 | partial | partial | partial | partial | partial | partial | partial | yes |
| firecracker | Linux | 3 | partial | partial | partial | partial | partial | partial | partial | yes |
| wasm | Linux | 0/2 | partial | partial | partial | partial | partial | partial | partial | yes |
| wasm | Windows | 0/2 | planned | planned | planned | planned | planned | planned | planned | yes |

## Audit questions

Each backend row should answer:

```text
does the backend exist?
can it be detected?
can it list targets?
can it inspect one target?
can it mutate lifecycle safely?
can it snapshot/export?
does it return stable exit codes?
does it leak raw tool errors?
does it write events/timing?
```

The checks should run at startup/init where cheap and safe, then again when a
command needs a specific backend capability.
