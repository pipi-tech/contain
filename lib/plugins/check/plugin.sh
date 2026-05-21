#!/usr/bin/env bash
# ==============================================================================
# Contain Block
# ==============================================================================
# name: logic.plugins.check
# type: plugin
# layer: lib/plugins/check
# purpose: Checks Contain system readiness and reports missing dependencies.
# inputs:
#   - CONTAIN_ROOT
#   - CONTAIN_DATA_DIR
#   - CONTAIN_CONFIG_DIR
#   - CONTAIN_LOGIC_DIR
#   - config/policies/check.env
# outputs:
#   - human-readable readiness report
#   - plugin timing rows
#   - exit code 0 when required checks pass
#   - exit code 1 when required checks fail
# commands:
#   - check
# hooks:
#   - command.check
# depends:
#   - bash
#   - command -v
#   - lib/core/timing/timing.sh
# policy:
#   - required missing = fail
#   - optional missing = report only
# timing:
#   records:
#     - plugin.check.policy
#     - plugin.check.core
#     - plugin.check.required-tools
#     - plugin.check.optional-tools
#     - plugin.check.result
# parallel_safe: true
# mutates_state: true
# notes:
#   Required checks can fail the command. Optional checks are informational and
#   must never stop execution, even when the CLI uses set -euo pipefail.
#
#   This plugin now records its internal phases so Contain can distinguish CLI
#   wrapper time from actual plugin work.
# ==============================================================================

# ------------------------------------------------------------------------------
# Contain Function Block
# ------------------------------------------------------------------------------
# name: logic.plugins.check.phase_start
# type: function
# layer: lib/plugins/check
# purpose: Captures a start timestamp pair for a check plugin phase.
# outputs:
#   - CONTAIN_CHECK_PHASE_START_MS
#   - CONTAIN_CHECK_PHASE_START_ISO
# calls:
#   - contain_timing_now_ms
#   - contain_timing_now_iso
# parallel_safe: false
# mutates_state: true
# ------------------------------------------------------------------------------
contain_check_phase_start() {
    CONTAIN_CHECK_PHASE_START_MS="$(contain_timing_now_ms)"
    CONTAIN_CHECK_PHASE_START_ISO="$(contain_timing_now_iso)"

    export CONTAIN_CHECK_PHASE_START_MS
    export CONTAIN_CHECK_PHASE_START_ISO
}

# ------------------------------------------------------------------------------
# Contain Function Block
# ------------------------------------------------------------------------------
# name: logic.plugins.check.phase_end
# type: function
# layer: lib/plugins/check
# purpose: Writes a plugin timing row for a completed check plugin phase.
# inputs:
#   - phase name
#   - detail
# outputs:
#   - data/timing/operation/operations.tsv row
# calls:
#   - contain_timing_write_operation
# parallel_safe: false
# mutates_state: true
# ------------------------------------------------------------------------------
contain_check_phase_end() {
    local phase_name="${1:-plugin.check.unknown}"
    local detail="${2:-}"

    local phase_end_ms
    local phase_end_iso
    local phase_duration_ms

    phase_end_ms="$(contain_timing_now_ms)"
    phase_end_iso="$(contain_timing_now_iso)"
    phase_duration_ms="$(contain_timing_duration_ms "$CONTAIN_CHECK_PHASE_START_MS" "$phase_end_ms")"

    contain_timing_write_operation \
        "${CONTAIN_OPERATION_ID:-plugin-check-manual}" \
        "$phase_name" \
        "check" \
        "$CONTAIN_CHECK_PHASE_START_ISO" \
        "$phase_end_iso" \
        "$phase_duration_ms" \
        "sequential" \
        "lib/plugins/check" \
        "$detail"

    return 0
}

# ------------------------------------------------------------------------------
# Contain Function Block
# ------------------------------------------------------------------------------
# name: logic.plugins.check.load_policy
# type: function
# layer: lib/plugins/check
# purpose: Loads check policy and applies safe defaults.
# inputs:
#   - config/policies/check.env
# outputs:
#   - CONTAIN_CHECK_REQUIRED_MISSING_BEHAVIOR
#   - CONTAIN_CHECK_OPTIONAL_MISSING_BEHAVIOR
#   - CONTAIN_CHECK_REQUIRED_TOOLS
#   - CONTAIN_CHECK_OPTIONAL_TOOLS
# parallel_safe: true
# mutates_state: true
# ------------------------------------------------------------------------------
contain_check_load_policy() {
    local policy_file="$CONTAIN_CONFIG_DIR/policies/check.env"

    if [ -f "$policy_file" ]; then
        # shellcheck source=/dev/null
        source "$policy_file"
    fi

    CONTAIN_CHECK_REQUIRED_MISSING_BEHAVIOR="${CONTAIN_CHECK_REQUIRED_MISSING_BEHAVIOR:-fail}"
    CONTAIN_CHECK_OPTIONAL_MISSING_BEHAVIOR="${CONTAIN_CHECK_OPTIONAL_MISSING_BEHAVIOR:-report}"
    CONTAIN_CHECK_REQUIRED_TOOLS="${CONTAIN_CHECK_REQUIRED_TOOLS:-find grep sed awk xargs git}"
    CONTAIN_CHECK_OPTIONAL_TOOLS="${CONTAIN_CHECK_OPTIONAL_TOOLS:-parallel lxc docker virsh tree}"

    return 0
}

# ------------------------------------------------------------------------------
# Contain Function Block
# ------------------------------------------------------------------------------
# name: logic.plugins.check.command_status
# type: function
# layer: lib/plugins/check
# purpose: Reports whether a shell command exists.
# inputs:
#   - command name
# outputs:
#   - ok
#   - missing
# parallel_safe: true
# mutates_state: false
# ------------------------------------------------------------------------------
contain_check_command_status() {
    local command_name="$1"

    if command -v "$command_name" >/dev/null 2>&1; then
        echo "ok"
    else
        echo "missing"
    fi

    return 0
}

# ------------------------------------------------------------------------------
# Contain Function Block
# ------------------------------------------------------------------------------
# name: logic.plugins.check.dir_status
# type: function
# layer: lib/plugins/check
# purpose: Reports whether a required directory exists.
# inputs:
#   - directory path
# outputs:
#   - ok
#   - missing
# parallel_safe: true
# mutates_state: false
# ------------------------------------------------------------------------------
contain_check_dir_status() {
    local dir_path="$1"

    if [ -d "$dir_path" ]; then
        echo "ok"
    else
        echo "missing"
    fi

    return 0
}

# ------------------------------------------------------------------------------
# Contain Function Block
# ------------------------------------------------------------------------------
# name: logic.plugins.check.run
# type: function
# layer: lib/plugins/check
# purpose: Runs Contain readiness checks and records plugin phase timing.
# inputs:
#   - Contain runtime paths
#   - check policy
# outputs:
#   - readiness report
#   - plugin timing rows
#   - return code 0 or 1
# calls:
#   - contain_check_load_policy
#   - contain_check_dir_status
#   - contain_check_command_status
#   - contain_timing_write_operation
# parallel_safe: false
# mutates_state: true
# ------------------------------------------------------------------------------
contain_check_run() {
    local failed=0

    contain_check_phase_start
    contain_check_load_policy
    contain_check_phase_end "plugin.check.policy" "Loaded check policy"

    echo "Contain check"
    echo

    echo "Policy:"
    printf "  %-16s %s\n" "required:" "$CONTAIN_CHECK_REQUIRED_MISSING_BEHAVIOR"
    printf "  %-16s %s\n" "optional:" "$CONTAIN_CHECK_OPTIONAL_MISSING_BEHAVIOR"

    echo
    echo "Core:"
    printf "  %-12s %s\n" "root:" "$CONTAIN_ROOT"

    local entry
    local label
    local path
    local status

    contain_check_phase_start

    for entry in \
        "data:$CONTAIN_DATA_DIR" \
        "config:$CONTAIN_CONFIG_DIR" \
        "logic:$CONTAIN_LOGIC_DIR"
    do
        label="${entry%%:*}"
        path="${entry#*:}"

        status="$(contain_check_dir_status "$path")"
        printf "  %-12s %s\n" "$label:" "$status"

        if [ "$status" != "ok" ]; then
            failed=1
        fi
    done

    contain_check_phase_end "plugin.check.core" "Checked core Contain directories"

    echo
    echo "Shell tools required:"

    local tool

    contain_check_phase_start

    for tool in $CONTAIN_CHECK_REQUIRED_TOOLS; do
        status="$(contain_check_command_status "$tool")"
        printf "  %-12s %s\n" "$tool:" "$status"

        if [ "$status" != "ok" ]; then
            failed=1
        fi
    done

    contain_check_phase_end "plugin.check.required-tools" "Checked required shell tools"

    echo
    echo "Shell tools optional:"

    contain_check_phase_start

    for tool in $CONTAIN_CHECK_OPTIONAL_TOOLS; do
        status="$(contain_check_command_status "$tool")"
        printf "  %-12s %s\n" "$tool:" "$status"
    done

    contain_check_phase_end "plugin.check.optional-tools" "Checked optional shell tools"

    echo

    contain_check_phase_start

    if [ "$failed" -eq 0 ]; then
        echo "Result: ok"
        contain_check_phase_end "plugin.check.result" "Check result ok"
        return 0
    fi

    echo "Result: failed"
    contain_check_phase_end "plugin.check.result" "Check result failed"
    return 1
}
