#!/usr/bin/env bash
# ==============================================================================
# Contain Block
# ==============================================================================
# name: logic.core.registry.plugins
# type: registry-engine
# layer: logic/core/registry
# purpose: Builds and reads the Contain plugin registry.
# inputs:
#   - plugin manifest files
# outputs:
#   - data/registry/linux/plugins/plugins.tsv
# commands:
#   - internal plugin registry functions
# parallel_safe: false
# mutates_state: true
# notes:
#   This registry engine describes available plugin engines.
# ==============================================================================

contain_registry_build_plugins() {
    contain_registry_init

    printf "plugin_name\tplugin_type\tcommands\thooks\tpath\thandler\tparallel_safe\tmutates_state\tdescription\n" \
        > "$CONTAIN_REGISTRY_PLUGINS"

    local manifest
    while IFS= read -r manifest; do
        unset CONTAIN_PLUGIN_NAME
        unset CONTAIN_PLUGIN_TYPE
        unset CONTAIN_PLUGIN_PATH
        unset CONTAIN_PLUGIN_COMMANDS
        unset CONTAIN_PLUGIN_HOOKS
        unset CONTAIN_PLUGIN_HANDLER
        unset CONTAIN_PLUGIN_PARALLEL_SAFE
        unset CONTAIN_PLUGIN_MUTATES_STATE
        unset CONTAIN_PLUGIN_DESCRIPTION

        # shellcheck source=/dev/null
        source "$manifest"

        printf "%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\n" \
            "${CONTAIN_PLUGIN_NAME:-unknown}" \
            "${CONTAIN_PLUGIN_TYPE:-unknown}" \
            "${CONTAIN_PLUGIN_COMMANDS:-}" \
            "${CONTAIN_PLUGIN_HOOKS:-}" \
            "${CONTAIN_PLUGIN_PATH:-}" \
            "${CONTAIN_PLUGIN_HANDLER:-}" \
            "${CONTAIN_PLUGIN_PARALLEL_SAFE:-false}" \
            "${CONTAIN_PLUGIN_MUTATES_STATE:-unknown}" \
            "${CONTAIN_PLUGIN_DESCRIPTION:-}" \
            >> "$CONTAIN_REGISTRY_PLUGINS"
    done < <(find "$CONTAIN_LOGIC_DIR/plugins" -name "manifest.env" -type f | sort)

    return 0
}

contain_registry_list_plugins() {
    contain_registry_init

    if [ ! -f "$CONTAIN_REGISTRY_PLUGINS" ]; then
        contain_registry_build_plugins
    fi

    awk -F '\t' '
        NR == 1 { next }
        {
            printf "  %-12s %-12s %-20s %-28s %s\n", $1 ":", $2, $3, $6, $9
        }
    ' "$CONTAIN_REGISTRY_PLUGINS"
}

contain_registry_has_plugin() {
    local plugin_name="$1"

    contain_registry_init

    if [ ! -f "$CONTAIN_REGISTRY_PLUGINS" ]; then
        contain_registry_build_plugins
    fi

    awk -F '\t' -v name="$plugin_name" '
        NR > 1 && $1 == name { found=1 }
        END { exit found ? 0 : 1 }
    ' "$CONTAIN_REGISTRY_PLUGINS"
}
