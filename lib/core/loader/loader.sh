#!/usr/bin/env bash
# ==============================================================================
# Contain Block
# ==============================================================================
# name: logic.core.loader
# type: core
# layer: logic/core/loader
# purpose: Bootstraps Contain runtime paths and core environment variables.
# inputs:
#   - CONTAIN_ROOT from the CLI entry point
# outputs:
#   - CONTAIN_DATA_DIR
#   - CONTAIN_CONFIG_DIR
#   - CONTAIN_LOGIC_DIR
# depends:
#   - bash
# events:
#   emits:
#     - core.loader.loaded
# parallel_safe: false
# mutates_state: false
# notes:
#   This file is loaded early. Keep it small, predictable, and dependency-light.
# ==============================================================================

contain_loader_boot() {
    if [ -z "${CONTAIN_ROOT:-}" ]; then
        echo "Contain loader error: CONTAIN_ROOT is not set." >&2
        return 1
    fi

    CONTAIN_DATA_DIR="$CONTAIN_ROOT/data"
    CONTAIN_CONFIG_DIR="$CONTAIN_ROOT/config"
    CONTAIN_LOGIC_DIR="$CONTAIN_ROOT/lib"

    export CONTAIN_DATA_DIR
    export CONTAIN_CONFIG_DIR
    export CONTAIN_LOGIC_DIR

    return 0
}

contain_loader_check() {
    local missing=0
    local dir
    for dir in "$CONTAIN_DATA_DIR" "$CONTAIN_CONFIG_DIR" "$CONTAIN_LOGIC_DIR"; do
        if [ ! -d "$dir" ]; then
            echo "missing: $dir"
            missing=1
        fi
    done
    return "$missing"
}
