#!/usr/bin/env bash
# ==============================================================================
# Contain Block
# ==============================================================================
# name: logic.core.registry
# type: core-loader
# layer: logic/core/registry
# purpose: Initializes Contain registry paths and loads registry engines.
# inputs:
#   - CONTAIN_ROOT
#   - CONTAIN_DATA_DIR
#   - CONTAIN_LOGIC_DIR
# outputs:
#   - CONTAIN_REGISTRY_DIR
#   - CONTAIN_REGISTRY_PLUGINS_DIR
#   - CONTAIN_REGISTRY_COMMANDS_DIR
#   - CONTAIN_REGISTRY_PLUGINS
#   - CONTAIN_REGISTRY_COMMANDS
# depends:
#   - bash
#   - lib/core/registry/plugins.sh
#   - lib/core/registry/commands.sh
# events:
#   emits:
#     - registry.loaded
# parallel_safe: false
# mutates_state: true
# notes:
#   This file must stay small.
#
#   Registry engines live beside it:
#     - plugins.sh
#     - commands.sh
#
#   This keeps the registry graph-like instead of monolithic.
# ==============================================================================

contain_registry_init() {
    CONTAIN_REGISTRY_DIR="$CONTAIN_DATA_DIR/registry/linux"

    CONTAIN_REGISTRY_PLUGINS_DIR="$CONTAIN_REGISTRY_DIR/plugins"
    CONTAIN_REGISTRY_COMMANDS_DIR="$CONTAIN_REGISTRY_DIR/commands"

    CONTAIN_REGISTRY_PLUGINS="$CONTAIN_REGISTRY_PLUGINS_DIR/plugins.tsv"
    CONTAIN_REGISTRY_COMMANDS="$CONTAIN_REGISTRY_COMMANDS_DIR/commands.tsv"

    export CONTAIN_REGISTRY_DIR
    export CONTAIN_REGISTRY_PLUGINS_DIR
    export CONTAIN_REGISTRY_COMMANDS_DIR
    export CONTAIN_REGISTRY_PLUGINS
    export CONTAIN_REGISTRY_COMMANDS

    mkdir -p "$CONTAIN_REGISTRY_PLUGINS_DIR" "$CONTAIN_REGISTRY_COMMANDS_DIR"

    return 0
}

contain_registry_engine_file() {
    local engine_name="$1"

    echo "$CONTAIN_ROOT/lib/core/registry/$engine_name.sh"
}

contain_registry_load_engine() {
    local engine_name="$1"
    local engine_file

    engine_file="$(contain_registry_engine_file "$engine_name")"

    if [ ! -f "$engine_file" ]; then
        echo "Contain registry error: missing registry engine: $engine_file" >&2
        return 1
    fi

    # shellcheck source=/dev/null
    source "$engine_file"

    return 0
}

contain_registry_load() {
    contain_registry_init

    contain_registry_load_engine "plugins"
    contain_registry_load_engine "commands"

    return 0
}

contain_registry_build_all() {
    contain_registry_init

    contain_registry_build_plugins
    contain_registry_build_commands

    return 0
}
