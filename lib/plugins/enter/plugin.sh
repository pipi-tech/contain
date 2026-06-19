#!/usr/bin/env bash

contain_enter_run() {
    local target="${1:-}"

    if [ -z "$target" ]; then
        echo "Usage: contain enter <target>" >&2
        echo ""
        echo "  target can be a Proxmox VM/CT ID (number) or a registered name."
        echo ""
        echo "  LXC container  → pct enter <id>"
        echo "  KVM/QEMU VM    → qm terminal <id>"
        return 1
    fi

    local guard_status
    if contain_target_guard_backend_action "$target" "enter"; then guard_status=0; else guard_status="$?"; fi
    [ "$guard_status" -eq 2 ] || return "$guard_status"

    local backend="${CONTAIN_DEFAULT_BACKEND:-proxmox}"
    local engine_file="$CONTAIN_ROOT/lib/plugins/engine/${backend}.sh"

    if [ ! -f "$engine_file" ]; then
        echo "contain enter: unknown backend: $backend" >&2
        return 1
    fi

    # shellcheck source=/dev/null
    source "$engine_file"

    contain_event_emit "target.enter" "enter" "ok" "Entering $target via $backend"

    "contain_${backend}_enter" "$target"
}
