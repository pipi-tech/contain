#!/usr/bin/env bash

contain_start_run() {
    local target="${1:-}"

    if [ -z "$target" ]; then
        echo "Usage: contain start <target>" >&2
        return 1
    fi

    local backend="${CONTAIN_DEFAULT_BACKEND:-proxmox}"
    local engine_file="$CONTAIN_ROOT/lib/plugins/engine/${backend}.sh"

    if [ ! -f "$engine_file" ]; then
        echo "contain start: unknown backend: $backend" >&2
        return 1
    fi

    # shellcheck source=/dev/null
    source "$engine_file"

    "contain_${backend}_start" "$target"
}
