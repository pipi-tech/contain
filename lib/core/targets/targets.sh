#!/usr/bin/env bash

CONTAIN_TARGET_HELPER="$CONTAIN_ROOT/lib/core/targets/targets.py"

contain_target_require_runtime() {
    if ! command -v python3 >/dev/null 2>&1; then
        echo "contain target: Python 3 or another configured JSON provider is required" >&2
        return 1
    fi
    if [ ! -f "$CONTAIN_TARGET_HELPER" ]; then
        echo "contain target: JSON helper not found: $CONTAIN_TARGET_HELPER" >&2
        return 1
    fi
}

contain_target_run_helper() {
    contain_target_require_runtime || return 1
    python3 "$CONTAIN_TARGET_HELPER" "$@"
}

contain_target_exists() {
    contain_target_run_helper exists "$1" >/dev/null 2>&1
}

contain_target_guard_backend_action() {
    local target="$1"
    local action="$2"
    contain_target_run_helper guard "$target" "$action"
}
