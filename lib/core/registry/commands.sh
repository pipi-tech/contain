#!/usr/bin/env bash
# ==============================================================================
# Contain Block
# ==============================================================================
# name: logic.core.registry.commands
# type: registry-engine
# layer: logic/core/registry
# purpose: Builds and reads the Contain command-to-handler registry.
# inputs:
#   - plugin manifest files
# outputs:
#   - data/registry/linux/commands/commands.tsv
# commands:
#   - internal command registry functions
# parallel_safe: false
# mutates_state: true
# notes:
#   This registry engine maps command names to plugin handlers.
#
#   Example:
#     lifecycle -> lifecycle plugin -> contain_lifecycle_run
# ==============================================================================

contain_registry_build_commands() {
    contain_registry_init

    printf "command\tplugin_name\thandler\tpath\tparallel_safe\tmutates_state\tdescription\n" \
        > "$CONTAIN_REGISTRY_COMMANDS"

    local manifest
    while IFS= read -r manifest; do
        unset CONTAIN_PLUGIN_NAME
        unset CONTAIN_PLUGIN_PATH
        unset CONTAIN_PLUGIN_COMMANDS
        unset CONTAIN_PLUGIN_HANDLER
        unset CONTAIN_PLUGIN_PARALLEL_SAFE
        unset CONTAIN_PLUGIN_MUTATES_STATE
        unset CONTAIN_PLUGIN_DESCRIPTION

        # shellcheck source=/dev/null
        source "$manifest"

        local command_name
        for command_name in ${CONTAIN_PLUGIN_COMMANDS:-}; do
            printf "%s\t%s\t%s\t%s\t%s\t%s\t%s\n" \
                "$command_name" \
                "${CONTAIN_PLUGIN_NAME:-unknown}" \
                "${CONTAIN_PLUGIN_HANDLER:-}" \
                "${CONTAIN_PLUGIN_PATH:-}" \
                "${CONTAIN_PLUGIN_PARALLEL_SAFE:-false}" \
                "${CONTAIN_PLUGIN_MUTATES_STATE:-unknown}" \
                "${CONTAIN_PLUGIN_DESCRIPTION:-}" \
                >> "$CONTAIN_REGISTRY_COMMANDS"
        done
    done < <(find "$CONTAIN_LOGIC_DIR/plugins" -name "manifest.env" -type f | sort)

    return 0
}

contain_registry_list_commands() {
    contain_registry_init

    if [ ! -f "$CONTAIN_REGISTRY_COMMANDS" ]; then
        contain_registry_build_commands
    fi

    awk -F '\t' '
        NR == 1 { next }
        {
            printf "  %-14s %-12s %-28s %s\n", $1, $2, $3, $7
        }
    ' "$CONTAIN_REGISTRY_COMMANDS"
}

contain_registry_has_command() {
    local command_name="$1"

    contain_registry_init

    if [ ! -f "$CONTAIN_REGISTRY_COMMANDS" ]; then
        contain_registry_build_commands
    fi

    awk -F '\t' -v cmd="$command_name" '
        NR > 1 && $1 == cmd { found=1 }
        END { exit found ? 0 : 1 }
    ' "$CONTAIN_REGISTRY_COMMANDS"
}

contain_registry_command_handler() {
    local command_name="$1"

    contain_registry_init

    if [ ! -f "$CONTAIN_REGISTRY_COMMANDS" ]; then
        contain_registry_build_commands
    fi

    awk -F '\t' -v cmd="$command_name" '
        NR > 1 && $1 == cmd { print $3; found=1; exit }
        END { exit found ? 0 : 1 }
    ' "$CONTAIN_REGISTRY_COMMANDS"
}

contain_registry_command_path() {
    local command_name="$1"

    contain_registry_init

    if [ ! -f "$CONTAIN_REGISTRY_COMMANDS" ]; then
        contain_registry_build_commands
    fi

    awk -F '\t' -v cmd="$command_name" '
        NR > 1 && $1 == cmd { print $4; found=1; exit }
        END { exit found ? 0 : 1 }
    ' "$CONTAIN_REGISTRY_COMMANDS"
}
