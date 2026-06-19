#!/usr/bin/env bash

contain_init_run() {
    if [ "${1:-}" = "target" ]; then
        shift
        local name="${1:-}"
        [ -n "$name" ] || { echo "Usage: contain init target <name> [options]" >&2; return 1; }
        shift
        contain_plugin_invoke_command target create "$name" "$@"
        return "$?"
    fi

    if [ ! -f "$CONTAIN_ROOT/install.sh" ]; then
        echo "contain init: setup helper not found: $CONTAIN_ROOT/install.sh" >&2
        return 1
    fi

    bash "$CONTAIN_ROOT/install.sh" "$@"
}
