#!/usr/bin/env bash
# ==============================================================================
# Contain Block
# ==============================================================================
# name: logic.plugins.lifecycle
# type: plugin
# layer: lib/plugins/lifecycle
# purpose: Provides placeholder timing for Contain session lifecycle records.
# inputs:
#   - CONTAIN_OPERATION_ID
#   - Contain timing helpers
#   - current user
#   - current Contain project root
#   - optional session name
# outputs:
#   - lifecycle session placeholder report
#   - generated session name when no name is provided
#   - lifecycle timing rows
# commands:
#   - lifecycle
# hooks:
#   - command.lifecycle
# depends:
#   - bash
#   - lib/core/timing/timing.sh
# timing:
#   records:
#     - plugin.lifecycle.session-context
#     - plugin.lifecycle.before-state
#     - plugin.lifecycle.during-activity
#     - plugin.lifecycle.after-state
#     - plugin.lifecycle.result-report
# parallel_safe: true
# mutates_state: true
# notes:
#   This is not a real session capture engine yet.
#   It reserves the shape for before, during, after, and result reporting.
#
#   before = captured state before operation
#   during = activity record from terminal/events/trace/timing streams
#   after = captured state after operation
#   result = report comparing before + during + after
#
#   Session names may be supplied by the user or generated automatically.
# ==============================================================================

contain_lifecycle_phase_start() {
    CONTAIN_LIFECYCLE_PHASE_START_MS="$(contain_timing_now_ms)"
    CONTAIN_LIFECYCLE_PHASE_START_ISO="$(contain_timing_now_iso)"

    export CONTAIN_LIFECYCLE_PHASE_START_MS
    export CONTAIN_LIFECYCLE_PHASE_START_ISO
}

contain_lifecycle_phase_end() {
    local phase_name="${1:-plugin.lifecycle.unknown}"
    local detail="${2:-}"

    local phase_end_ms
    local phase_end_iso
    local phase_duration_ms

    phase_end_ms="$(contain_timing_now_ms)"
    phase_end_iso="$(contain_timing_now_iso)"
    phase_duration_ms="$(contain_timing_duration_ms "$CONTAIN_LIFECYCLE_PHASE_START_MS" "$phase_end_ms")"

    contain_timing_write_operation \
        "${CONTAIN_OPERATION_ID:-plugin-lifecycle-manual}" \
        "$phase_name" \
        "lifecycle" \
        "$CONTAIN_LIFECYCLE_PHASE_START_ISO" \
        "$phase_end_iso" \
        "$phase_duration_ms" \
        "sequential" \
        "lib/plugins/lifecycle" \
        "$detail"

    return 0
}

contain_lifecycle_project_name() {
    basename "${CONTAIN_ROOT:-unknown-project}"
}

contain_lifecycle_generated_session_name() {
    local adjectives="amber blue bright calm copper dark golden green hidden loud quiet red silver tiny wild"
    local nouns="comet forest harbor moon river signal stone tower valley wolf ember cloud field path"

    local adjective_count
    local noun_count
    local adjective_index
    local noun_index
    local adjective
    local noun

    adjective_count="$(printf "%s\n" $adjectives | wc -l)"
    noun_count="$(printf "%s\n" $nouns | wc -l)"

    adjective_index=$((RANDOM % adjective_count + 1))
    noun_index=$((RANDOM % noun_count + 1))

    adjective="$(printf "%s\n" $adjectives | sed -n "${adjective_index}p")"
    noun="$(printf "%s\n" $nouns | sed -n "${noun_index}p")"

    printf "%s-%s\n" "$adjective" "$noun"
}

contain_lifecycle_session_name() {
    local provided_name="${1:-}"

    if [ -n "$provided_name" ]; then
        echo "$provided_name"
        return 0
    fi

    contain_lifecycle_generated_session_name
}

contain_lifecycle_run() {
    local session_name
    local project_name

    session_name="$(contain_lifecycle_session_name "${1:-}")"
    project_name="$(contain_lifecycle_project_name)"

    echo "Contain lifecycle"
    echo

    contain_lifecycle_phase_start
    echo "Session:"
    printf "  %-12s %s\n" "name:" "$session_name"
    printf "  %-12s %s\n" "user:" "${USER:-unknown-user}"
    printf "  %-12s %s\n" "project:" "$project_name"
    printf "  %-12s %s\n" "target:" "placeholder-target"
    printf "  %-12s %s\n" "provider:" "placeholder-provider"
    printf "  %-12s %s\n" "operation:" "placeholder-operation"
    contain_lifecycle_phase_end "plugin.lifecycle.session-context" "Recorded lifecycle session context: $session_name"

    echo

    echo "State records:"

    contain_lifecycle_phase_start
    printf "  %-12s %s\n" "before:" "placeholder state before operation"
    contain_lifecycle_phase_end "plugin.lifecycle.before-state" "Reserved before state capture slot for $session_name"

    contain_lifecycle_phase_start
    printf "  %-12s %s\n" "after:" "placeholder state after operation"
    contain_lifecycle_phase_end "plugin.lifecycle.after-state" "Reserved after state capture slot for $session_name"

    echo

    echo "Activity records:"

    contain_lifecycle_phase_start
    printf "  %-12s %s\n" "during:" "terminal/events/trace/timing streams"
    contain_lifecycle_phase_end "plugin.lifecycle.during-activity" "Reserved during activity stream view for $session_name"

    echo

    echo "Result:"

    contain_lifecycle_phase_start
    printf "  %-12s %s\n" "status:" "placeholder"
    printf "  %-12s %s\n" "report:" "future before+during+after summary"
    contain_lifecycle_phase_end "plugin.lifecycle.result-report" "Reserved lifecycle result report slot for $session_name"

    return 0
}
