# backend capability matrix

This matrix tracks what each backend can do per OS.

The x-axis is the contain command surface:

```text
Backend | OS | check | list | status | start | stop | enter | snap | events/timing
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

| Backend | OS | check | list | status | start | stop | enter | snap | events/timing |
|---|---|---:|---:|---:|---:|---:|---:|---:|---:|
| podman | Linux | unknown | unknown | unknown | unknown | unknown | unknown | unknown | yes |
| docker | Linux | unknown | unknown | unknown | unknown | unknown | unknown | unknown | yes |
| virsh/KVM | Linux | unknown | unknown | unknown | unknown | unknown | unknown | unknown | yes |
| lxc/lxd | Linux | planned | planned | planned | planned | planned | planned | planned | yes |

## Windows-native workloads

| Backend | OS | check | list | status | start | stop | enter | snap | events/timing |
|---|---|---:|---:|---:|---:|---:|---:|---:|---:|
| wsl | Windows | partial | partial | partial | partial | partial | partial | partial | yes |
| docker | Windows | detect | planned | planned | planned | planned | planned | planned | yes |
| hyperv | Windows | detect | planned | planned | planned | planned | planned | planned | yes |

## Remote and infrastructure backends

| Backend | OS | check | list | status | start | stop | enter | snap | events/timing |
|---|---|---:|---:|---:|---:|---:|---:|---:|---:|
| proxmox | Linux | unknown | unknown | unknown | unknown | unknown | unknown | unknown | yes |
| proxmox | Windows | planned | planned | planned | planned | planned | planned | planned | yes |
| firecracker | Linux | unknown | unknown | unknown | unknown | unknown | unknown | unknown | yes |
| wasm | Linux | unknown | unknown | unknown | unknown | unknown | unknown | unknown | yes |
| wasm | Windows | unknown | unknown | unknown | unknown | unknown | unknown | unknown | yes |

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
