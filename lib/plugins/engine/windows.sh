#!/usr/bin/env bash
# ==============================================================================
# Contain Block  --  WINDOWS / TERMUX LAYER  (the #1 job: C)
# ==============================================================================
# name: lib.plugins.engine.windows
# type: engine
# layer: lib/plugins/engine
# platform: Windows AND Termux (Android)  -- the "no libvirt, no Proxmox" side
# purpose: run/manage isolated workloads with whatever the host actually has,
#          so `contain` works on any PC / phone, not just KVM hosts.
# inputs:
#   - CONTAIN_WINDOWS_MECH   which mechanism to drive (see table; default: auto)
# mechanism options (DECISION PENDING -- see the question to the user):
#   wsl     -> Windows: drive distros via `wsl.exe -d <name> ...`        (lightest)
#   docker  -> Windows/phone: Docker Desktop / podman containers
#   hyperv  -> Windows Pro: real VMs via PowerShell Hyper-V cmdlets
#   proot   -> Termux: `proot-distro` containers (no root on Android)
# notes:
#   Mirrors the virsh provider contract exactly:
#   contain_windows_{list,status,start,stop,enter,snap}. Snapshots here defer to
#   the snap plugin's windows provider for folder-level state where the mechanism
#   has no native snapshot (e.g. docker/proot).
# STATUS: STUB / shape. Signatures + intent only. Mechanism TBD, then codify.
# ==============================================================================

CONTAIN_WINDOWS_MECH="${CONTAIN_WINDOWS_MECH:-auto}"

contain_windows_list() {
    echo "Workloads (Windows/Termux via $CONTAIN_WINDOWS_MECH):"
    # TODO: wsl -> `wsl.exe -l -v`; docker -> `docker ps -a`; proot -> `proot-distro list`.
    echo "  (stub — mechanism not yet wired)"
    return 0
}

contain_windows_status() {
    local target="${1:?Usage: contain status <target>}"
    # TODO: report running/stopped + resource use for the chosen mechanism.
    echo "STUB contain_windows_status [$CONTAIN_WINDOWS_MECH]: $target" >&2
    return 0
}

contain_windows_start() {
    local target="${1:?Usage: contain start <target>}"
    # TODO: wsl -> `wsl -d $target`; docker -> `docker start`; proot -> `proot-distro login`.
    echo "STUB contain_windows_start [$CONTAIN_WINDOWS_MECH]: $target" >&2
    return 0
}

contain_windows_stop() {
    local target="${1:?Usage: contain stop <target>}"
    # TODO: wsl -> `wsl -t $target`; docker -> `docker stop`.
    echo "STUB contain_windows_stop [$CONTAIN_WINDOWS_MECH]: $target" >&2
    return 0
}

contain_windows_enter() {
    local target="${1:?Usage: contain enter <target>}"
    # TODO: open an interactive shell into the workload (exec, like virsh console).
    echo "STUB contain_windows_enter [$CONTAIN_WINDOWS_MECH]: $target" >&2
    return 0
}

contain_windows_snap() {
    local target="${1:?Usage: contain snap <target> [name]}"
    local name="${2:-snap-$(date +%Y%m%d%H%M%S)}"
    # TODO: hyperv -> Checkpoint-VM; docker -> `docker commit`;
    #       wsl/proot -> defer to snap's windows provider on the rootfs/folder.
    echo "STUB contain_windows_snap [$CONTAIN_WINDOWS_MECH]: $target @ $name" >&2
    return 0
}
