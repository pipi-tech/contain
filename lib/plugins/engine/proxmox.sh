#!/usr/bin/env bash
# ==============================================================================
# Contain Block
# ==============================================================================
# name: lib.plugins.engine.proxmox
# type: engine
# layer: lib/plugins/engine
# purpose: Proxmox backend — wraps pvesh, qm, and pct, local or remote via SSH.
# inputs:
#   - CONTAIN_PROXMOX_HOST     empty = run locally on this machine
#                               set   = SSH to that host first (e.g. 192.168.1.10)
#   - CONTAIN_PROXMOX_SSH_USER (default: root)
#   - CONTAIN_PROXMOX_NODE     (default: pve)
# depends:
#   - pvesh / qm / pct  on the target host (ships with proxmox-ve)
#   - jq                on this machine (for parsing pvesh JSON output)
#   - ssh               on this machine (for remote mode)
# notes:
#   All pvesh/qm/pct calls go through _contain_proxmox_run() or
#   _contain_proxmox_enter_interactive(). Switching from local to remote
#   is a one-line change in config/defaults/contain.env:
#
#     CONTAIN_PROXMOX_HOST="192.168.1.10"
#
#   SSH key auth must be set up first: ssh-copy-id root@<host>
# ==============================================================================

CONTAIN_PROXMOX_HOST="${CONTAIN_PROXMOX_HOST:-}"
CONTAIN_PROXMOX_SSH_USER="${CONTAIN_PROXMOX_SSH_USER:-root}"
CONTAIN_PROXMOX_NODE="${CONTAIN_PROXMOX_NODE:-pve}"

# ------------------------------------------------------------------------------
# Run a non-interactive command on the Proxmox host (local or remote).
# Used for pvesh queries, qm start/stop, pct start/stop, snapshots.
# Output is captured by the caller.
# ------------------------------------------------------------------------------
_contain_proxmox_run() {
    if [ -n "$CONTAIN_PROXMOX_HOST" ]; then
        ssh -o BatchMode=yes \
            "${CONTAIN_PROXMOX_SSH_USER}@${CONTAIN_PROXMOX_HOST}" \
            "$@"
    else
        "$@"
    fi
}

# ------------------------------------------------------------------------------
# Open an interactive TTY session on the Proxmox host.
# Used only by contain_proxmox_enter — replaces the current process.
# ------------------------------------------------------------------------------
_contain_proxmox_enter_interactive() {
    if [ -n "$CONTAIN_PROXMOX_HOST" ]; then
        exec ssh -t \
            "${CONTAIN_PROXMOX_SSH_USER}@${CONTAIN_PROXMOX_HOST}" \
            "$@"
    else
        exec "$@"
    fi
}

# ------------------------------------------------------------------------------
# Resolve the type ("lxc" or "qemu") for a given Proxmox ID.
# Checks the registry first; falls back to a live pvesh query.
# ------------------------------------------------------------------------------
_contain_proxmox_type() {
    local target_id="$1"
    local node="${CONTAIN_PROXMOX_NODE:-pve}"

    local reg_file="$CONTAIN_DATA_DIR/registry/${target_id}.json"
    if [ -f "$reg_file" ]; then
        local cached_type
        cached_type=$(jq -r '.type // empty' "$reg_file" 2>/dev/null)
        if [ -n "$cached_type" ]; then
            echo "$cached_type"
            return 0
        fi
    fi

    if _contain_proxmox_run pvesh get "/nodes/${node}/lxc/${target_id}/status/current" \
        --output-format json >/dev/null 2>&1; then
        echo "lxc"
        return 0
    fi

    if _contain_proxmox_run pvesh get "/nodes/${node}/qemu/${target_id}/status/current" \
        --output-format json >/dev/null 2>&1; then
        echo "qemu"
        return 0
    fi

    echo "unknown"
    return 1
}

# ------------------------------------------------------------------------------
# Resolve a human name to a numeric Proxmox ID.
# Checks registry first; falls back to a live pvesh name-match.
# ------------------------------------------------------------------------------
_contain_proxmox_resolve() {
    local target="$1"
    local node="${CONTAIN_PROXMOX_NODE:-pve}"

    if [[ "$target" =~ ^[0-9]+$ ]]; then
        echo "$target"
        return 0
    fi

    local reg_file="$CONTAIN_DATA_DIR/registry/${target}.json"
    if [ -f "$reg_file" ]; then
        local cached_id
        cached_id=$(jq -r '.id // empty' "$reg_file" 2>/dev/null)
        if [ -n "$cached_id" ]; then
            echo "$cached_id"
            return 0
        fi
    fi

    local found_id
    found_id=$(_contain_proxmox_run pvesh get "/nodes/${node}/lxc" \
        --output-format json 2>/dev/null \
        | jq -r --arg name "$target" '.[] | select(.name == $name) | .vmid' 2>/dev/null \
        | head -1)

    if [ -z "$found_id" ]; then
        found_id=$(_contain_proxmox_run pvesh get "/nodes/${node}/qemu" \
            --output-format json 2>/dev/null \
            | jq -r --arg name "$target" '.[] | select(.name == $name) | .vmid' 2>/dev/null \
            | head -1)
    fi

    if [ -n "$found_id" ]; then
        echo "$found_id"
        return 0
    fi

    echo ""
    return 1
}

# ------------------------------------------------------------------------------
# Cache a resolved target to the local registry.
# ------------------------------------------------------------------------------
_contain_proxmox_cache() {
    local name="$1"
    local id="$2"
    local type="$3"
    local node="${CONTAIN_PROXMOX_NODE:-pve}"

    mkdir -p "$CONTAIN_DATA_DIR/registry"
    printf '{"name":"%s","id":"%s","type":"%s","node":"%s","backend":"proxmox","host":"%s"}\n' \
        "$name" "$id" "$type" "$node" "${CONTAIN_PROXMOX_HOST:-local}" \
        > "$CONTAIN_DATA_DIR/registry/${name}.json"
    printf '{"name":"%s","id":"%s","type":"%s","node":"%s","backend":"proxmox","host":"%s"}\n' \
        "$name" "$id" "$type" "$node" "${CONTAIN_PROXMOX_HOST:-local}" \
        > "$CONTAIN_DATA_DIR/registry/${id}.json"
}

# ------------------------------------------------------------------------------
# contain list
# ------------------------------------------------------------------------------
contain_proxmox_list() {
    local node="${CONTAIN_PROXMOX_NODE:-pve}"
    local host_label="${CONTAIN_PROXMOX_HOST:-local}"

    echo "Proxmox host: $host_label  node: $node"
    echo ""

    echo "Containers (LXC):"
    _contain_proxmox_run pvesh get "/nodes/${node}/lxc" --output-format json 2>/dev/null \
        | jq -r '.[] | "  \(.vmid)\t\(.name // "-")\t\(.status)"' 2>/dev/null \
        | column -t -s $'\t' \
        || echo "  (none or pvesh unavailable)"

    echo ""
    echo "Virtual Machines (KVM):"
    _contain_proxmox_run pvesh get "/nodes/${node}/qemu" --output-format json 2>/dev/null \
        | jq -r '.[] | "  \(.vmid)\t\(.name // "-")\t\(.status)"' 2>/dev/null \
        | column -t -s $'\t' \
        || echo "  (none or pvesh unavailable)"
}

# ------------------------------------------------------------------------------
# contain status <target>
# ------------------------------------------------------------------------------
contain_proxmox_status() {
    local target="$1"
    local node="${CONTAIN_PROXMOX_NODE:-pve}"

    local id type
    id="$(_contain_proxmox_resolve "$target")" || { echo "target not found: $target" >&2; return 1; }
    type="$(_contain_proxmox_type "$id")"      || { echo "could not determine type for: $id" >&2; return 1; }

    echo "Target: $target  (id=$id  type=$type  node=$node  host=${CONTAIN_PROXMOX_HOST:-local})"
    echo ""

    if [ "$type" = "lxc" ]; then
        _contain_proxmox_run pvesh get "/nodes/${node}/lxc/${id}/status/current" \
            --output-format json 2>/dev/null \
            | jq -r '"  status:  \(.status)\n  uptime:  \(.uptime // 0)s\n  cpu:     \(.cpu // 0)\n  mem:     \(.mem // 0) / \(.maxmem // 0)"' \
            2>/dev/null \
            || _contain_proxmox_run pct status "$id"
    else
        _contain_proxmox_run pvesh get "/nodes/${node}/qemu/${id}/status/current" \
            --output-format json 2>/dev/null \
            | jq -r '"  status:  \(.status)\n  uptime:  \(.uptime // 0)s\n  cpu:     \(.cpu // 0)\n  mem:     \(.mem // 0) / \(.maxmem // 0)"' \
            2>/dev/null \
            || _contain_proxmox_run qm status "$id"
    fi
}

# ------------------------------------------------------------------------------
# contain start <target>
# ------------------------------------------------------------------------------
contain_proxmox_start() {
    local target="$1"

    local id type
    id="$(_contain_proxmox_resolve "$target")" || { echo "target not found: $target" >&2; return 1; }
    type="$(_contain_proxmox_type "$id")"      || { echo "could not determine type for: $id" >&2; return 1; }

    echo "Starting $target (id=$id  type=$type  host=${CONTAIN_PROXMOX_HOST:-local})..."

    if [ "$type" = "lxc" ]; then
        _contain_proxmox_run pct start "$id"
    else
        _contain_proxmox_run qm start "$id"
    fi
}

# ------------------------------------------------------------------------------
# contain stop <target>
# ------------------------------------------------------------------------------
contain_proxmox_stop() {
    local target="$1"

    local id type
    id="$(_contain_proxmox_resolve "$target")" || { echo "target not found: $target" >&2; return 1; }
    type="$(_contain_proxmox_type "$id")"      || { echo "could not determine type for: $id" >&2; return 1; }

    echo "Stopping $target (id=$id  type=$type  host=${CONTAIN_PROXMOX_HOST:-local})..."

    if [ "$type" = "lxc" ]; then
        _contain_proxmox_run pct stop "$id"
    else
        _contain_proxmox_run qm stop "$id"
    fi
}

# ------------------------------------------------------------------------------
# contain enter <target>
# LXC  → pct enter <id>
# QEMU → qm terminal <id>
# Remote → ssh -t root@host "pct enter <id>"  (TTY forwarded)
# ------------------------------------------------------------------------------
contain_proxmox_enter() {
    local target="$1"

    local id type
    id="$(_contain_proxmox_resolve "$target")" || { echo "target not found: $target" >&2; return 1; }
    type="$(_contain_proxmox_type "$id")"      || { echo "could not determine type for: $id" >&2; return 1; }

    _contain_proxmox_cache "$target" "$id" "$type"

    if [ "$type" = "lxc" ]; then
        _contain_proxmox_enter_interactive pct enter "$id"
    else
        _contain_proxmox_enter_interactive qm terminal "$id"
    fi
}

# ------------------------------------------------------------------------------
# contain snap <target> [name]
# ------------------------------------------------------------------------------
contain_proxmox_snap() {
    local target="$1"
    local snap_name="${2:-snap-$(date +%Y%m%d%H%M%S)}"

    local id type
    id="$(_contain_proxmox_resolve "$target")" || { echo "target not found: $target" >&2; return 1; }
    type="$(_contain_proxmox_type "$id")"      || { echo "could not determine type for: $id" >&2; return 1; }

    echo "Snapshotting $target as $snap_name (id=$id  host=${CONTAIN_PROXMOX_HOST:-local})..."

    if [ "$type" = "lxc" ]; then
        _contain_proxmox_run pct snapshot "$id" "$snap_name"
    else
        _contain_proxmox_run qm snapshot "$id" "$snap_name"
    fi
}
