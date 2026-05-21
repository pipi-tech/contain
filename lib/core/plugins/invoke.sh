#!/usr/bin/env bash
# ==============================================================================
# Contain Block
# ==============================================================================
# name: logic.core.plugins.invoke
# type: core
# layer: logic/core/plugins
# purpose: Invokes plugin command handlers through registry lookup.
# inputs:
#   - command name
#   - command arguments
#   - command registry
# outputs:
#   - plugin command output
#   - plugin command exit status
# depends:
#   - bash
#   - logic/core/plugins/loader.sh
#   - logic/core/registry/commands.sh
# parallel_safe: false
# mutates_state: true
# notes:
#   This is the generic command-to-engine bridge.
#
#   The CLI receives a command.
#   The registry identifies the engine.
#   The invoker calls the engine handler.
# ==============================================================================

contain_plugin_handler_exists() {
    local handler_name="$1"

    declare -F "$handler_name" >/dev/null 2>&1
}

contain_plugin_invoke_command() {
    local command_name="$1"
    shift || true

    local handler_name

    if ! contain_registry_has_command "$command_name"; then
        return 2
    fi

    contain_plugin_load_for_command "$command_name"

    handler_name="$(contain_plugin_handler_for_command "$command_name")"

    if [ -z "$handler_name" ]; then
        echo "Contain plugin error: no handler registered for command: $command_name" >&2
        return 1
    fi

    if ! contain_plugin_handler_exists "$handler_name"; then
        echo "Contain plugin error: handler not loaded: $handler_name" >&2
        return 1
    fi

    "$handler_name" "$@"
}
