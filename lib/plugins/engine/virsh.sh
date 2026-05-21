#!/usr/bin/env bash
# ==============================================================================
# Contain Block
# ==============================================================================
# name: lib.plugins.engine.virsh
# type: engine
# layer: lib/plugins/engine
# purpose: virsh/libvirt backend — manages KVM/QEMU VMs on local or remote hosts.
# inputs:
#   - CONTAIN_VIRSH_URI  (default: qemu:///system for local KVM)
#                         remote example: qemu+ssh://root@192.168.1.10/system
# depends:
#   - virsh   (libvirt-clients)
#   - virt-viewer or virt-manager (optional, for GUI console)
# notes:
#   URI controls local vs remote without changing any command syntax.
#   Set CONTAIN_VIRSH_URI in config/defaults/contain.env to switch targets.
# ==============================================================================

CONTAIN_VIRSH_URI="${CONTAIN_VIRSH_URI:-qemu:///system}"

_contain_virsh() {
    virsh -c "$CONTAIN_VIRSH_URI" "$@"
}

# ------------------------------------------------------------------------------
# contain list
# ------------------------------------------------------------------------------
contain_virsh_list() {
    echo "Virtual Machines (KVM via libvirt):"
    echo "  URI: $CONTAIN_VIRSH_URI"
    echo ""
    _contain_virsh list --all 2>/dev/null \
        | grep -v "^-\|^ Id" \
        | awk 'NF { printf "  %-6s %-24s %s\n", $1, $2, $3 }' \
        || echo "  (virsh unavailable or no VMs defined)"
}

# ------------------------------------------------------------------------------
# contain status <target>
# ------------------------------------------------------------------------------
contain_virsh_status() {
    local target="${1:-}"

    if [ -z "$target" ]; then
        echo "Usage: contain status <vm-name>" >&2
        return 1
    fi

    echo "VM: $target"
    echo ""
    _contain_virsh dominfo "$target" 2>/dev/null \
        | awk -F': *' '{ printf "  %-16s %s\n", $1":", $2 }' \
        || { echo "  not found: $target" >&2; return 1; }
}

# ------------------------------------------------------------------------------
# contain start <target>
# ------------------------------------------------------------------------------
contain_virsh_start() {
    local target="${1:-}"

    if [ -z "$target" ]; then
        echo "Usage: contain start <vm-name>" >&2
        return 1
    fi

    echo "Starting $target..."
    _contain_virsh start "$target"
}

# ------------------------------------------------------------------------------
# contain stop <target>
# ------------------------------------------------------------------------------
contain_virsh_stop() {
    local target="${1:-}"

    if [ -z "$target" ]; then
        echo "Usage: contain stop <vm-name>" >&2
        return 1
    fi

    echo "Stopping $target (graceful shutdown)..."
    _contain_virsh shutdown "$target"
}

# ------------------------------------------------------------------------------
# contain enter <target>
# Opens a text console. For GUI use virt-manager or virt-viewer separately.
# ------------------------------------------------------------------------------
contain_virsh_enter() {
    local target="${1:-}"

    if [ -z "$target" ]; then
        echo "Usage: contain enter <vm-name>" >&2
        return 1
    fi

    echo "Attaching console to $target (Ctrl+] to detach)..."
    exec _contain_virsh console "$target"
}

# ------------------------------------------------------------------------------
# contain snap <target> [name]
# ------------------------------------------------------------------------------
contain_virsh_snap() {
    local target="${1:-}"
    local snap_name="${2:-snap-$(date +%Y%m%d%H%M%S)}"

    if [ -z "$target" ]; then
        echo "Usage: contain snap <vm-name> [snapshot-name]" >&2
        return 1
    fi

    echo "Snapshotting $target as $snap_name..."
    _contain_virsh snapshot-create-as "$target" "$snap_name" \
        --description "contain snap $(date +%Y-%m-%d)" \
        --atomic
}
