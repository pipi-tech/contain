#!/usr/bin/env bash
# ==============================================================================
# Contain Block
# ==============================================================================
# name: logic.core.plugins.loader
# type: core
# layer: logic/core/plugins
# purpose: Loads plugin engine files from registry command records.
# inputs:
#   - command name
#   - data/registry/linux/commands/commands.tsv
# outputs:
#   - sourced plugin engine
# depends:
#   - bash
#   - logic/core/registry/commands.sh
# parallel_safe: false
# mutates_state: true
# notes:
#   This keeps interface/cli/kairos from manually sourcing each plugin.
# ==============================================================================

contain_plugin_path_for_command() {
    local command_name="$1"

    contain_registry_command_path "$command_name"
}

contain_plugin_handler_for_command() {
    local command_name="$1"

    contain_registry_command_handler "$command_name"
}

contain_plugin_load_for_command() {
    local command_name="$1"
    local plugin_path
    local plugin_file

    plugin_path="$(contain_plugin_path_for_command "$command_name")"
    plugin_file="$CONTAIN_ROOT/$plugin_path"

    if [ -z "$plugin_path" ]; then
        echo "Contain plugin error: no plugin path for command: $command_name" >&2
        return 1
    fi

    if [ ! -f "$plugin_file" ]; then
        echo "Contain plugin error: plugin file missing for command: $command_name" >&2
        echo "Missing: $plugin_file" >&2
        return 1
    fi

    # shellcheck source=/dev/null
    source "$plugin_file"

    return 0
}
