#!/usr/bin/env bash
# ==============================================================================
# Contain Block
# ==============================================================================
# name: logic.core.events
# type: core
# layer: logic/core/events
# purpose: Records Contain operation, output-group, and terminal command events.
# inputs:
#   - CONTAIN_ROOT
#   - CONTAIN_DATA_DIR
# outputs:
#   - data/events/streams/operations.tsv
#   - data/events/streams/terminal.tsv
#   - data/events/streams/passes.tsv
#   - data/events/streams/warnings.tsv
#   - data/events/streams/errors.tsv
#   - data/events/streams/audit.tsv
#   - data/events/streams/trace.tsv
# commands:
#   - internal event logging functions
# events:
#   emits:
#     - events.logger.loaded
# parallel_safe: false
# mutates_state: true
# notes:
#   Events are first-class Contain memory.
#
#   operations.tsv is the main internal operation stream.
#   terminal.tsv records explicit terminal commands run through Kairos.
#   pass/warning/error/audit/trace streams act like department tubes.
#
#   This does not use a central router. The sender chooses the output helper
#   that matches the intended department.
# ==============================================================================

contain_events_init() {
    CONTAIN_EVENTS_DIR="$CONTAIN_DATA_DIR/events"
    CONTAIN_EVENT_STREAMS_DIR="$CONTAIN_EVENTS_DIR/streams"

    CONTAIN_OPERATION_STREAM="$CONTAIN_EVENT_STREAMS_DIR/operations.tsv"
    CONTAIN_TERMINAL_STREAM="$CONTAIN_EVENT_STREAMS_DIR/terminal.tsv"
    CONTAIN_PASS_STREAM="$CONTAIN_EVENT_STREAMS_DIR/passes.tsv"
    CONTAIN_WARNING_STREAM="$CONTAIN_EVENT_STREAMS_DIR/warnings.tsv"
    CONTAIN_ERROR_STREAM="$CONTAIN_EVENT_STREAMS_DIR/errors.tsv"
    CONTAIN_AUDIT_STREAM="$CONTAIN_EVENT_STREAMS_DIR/audit.tsv"
    CONTAIN_TRACE_STREAM="$CONTAIN_EVENT_STREAMS_DIR/trace.tsv"

    export CONTAIN_EVENTS_DIR
    export CONTAIN_EVENT_STREAMS_DIR
    export CONTAIN_OPERATION_STREAM
    export CONTAIN_TERMINAL_STREAM
    export CONTAIN_PASS_STREAM
    export CONTAIN_WARNING_STREAM
    export CONTAIN_ERROR_STREAM
    export CONTAIN_AUDIT_STREAM
    export CONTAIN_TRACE_STREAM

    mkdir -p "$CONTAIN_EVENT_STREAMS_DIR"

    contain_event_ensure_stream "$CONTAIN_OPERATION_STREAM"
    contain_terminal_ensure_stream "$CONTAIN_TERMINAL_STREAM"
    contain_event_ensure_stream "$CONTAIN_PASS_STREAM"
    contain_event_ensure_stream "$CONTAIN_WARNING_STREAM"
    contain_event_ensure_stream "$CONTAIN_ERROR_STREAM"
    contain_event_ensure_stream "$CONTAIN_AUDIT_STREAM"
    contain_event_ensure_stream "$CONTAIN_TRACE_STREAM"

    return 0
}

contain_event_ensure_stream() {
    local stream_path="$1"

    if [ ! -f "$stream_path" ]; then
        printf "timestamp\tevent\tcommand\tstatus\tdetail\n" > "$stream_path"
    fi

    return 0
}

contain_terminal_ensure_stream() {
    local stream_path="$1"

    if [ ! -f "$stream_path" ]; then
        printf "timestamp\tuser\tpwd\tcommand\tcategory\texit_code\tsource\n" > "$stream_path"
    fi

    return 0
}

contain_event_now() {
    date +"%Y-%m-%dT%H:%M:%S%z"
}

contain_event_write() {
    local stream_path="$1"
    local event_name="${2:-unknown.event}"
    local command_name="${3:-unknown}"
    local status="${4:-info}"
    local detail="${5:-}"

    contain_events_init

    printf "%s\t%s\t%s\t%s\t%s\n" \
        "$(contain_event_now)" \
        "$event_name" \
        "$command_name" \
        "$status" \
        "$detail" \
        >> "$stream_path"

    return 0
}

contain_event_emit() {
    local event_name="${1:-unknown.event}"
    local command_name="${2:-unknown}"
    local status="${3:-info}"
    local detail="${4:-}"

    contain_event_write "$CONTAIN_OPERATION_STREAM" "$event_name" "$command_name" "$status" "$detail"
}

contain_event_pass() {
    local event_name="${1:-pass.event}"
    local command_name="${2:-unknown}"
    local detail="${3:-}"

    contain_event_write "$CONTAIN_PASS_STREAM" "$event_name" "$command_name" "ok" "$detail"
}

contain_event_warning() {
    local event_name="${1:-warning.event}"
    local command_name="${2:-unknown}"
    local detail="${3:-}"

    contain_event_write "$CONTAIN_WARNING_STREAM" "$event_name" "$command_name" "warning" "$detail"
}

contain_event_error() {
    local event_name="${1:-error.event}"
    local command_name="${2:-unknown}"
    local detail="${3:-}"

    contain_event_write "$CONTAIN_ERROR_STREAM" "$event_name" "$command_name" "failed" "$detail"
}

contain_event_audit() {
    local event_name="${1:-audit.event}"
    local command_name="${2:-unknown}"
    local detail="${3:-}"

    contain_event_write "$CONTAIN_AUDIT_STREAM" "$event_name" "$command_name" "audit" "$detail"
}

contain_event_trace() {
    local event_name="${1:-trace.event}"
    local command_name="${2:-unknown}"
    local detail="${3:-}"

    contain_event_write "$CONTAIN_TRACE_STREAM" "$event_name" "$command_name" "trace" "$detail"
}

contain_terminal_category() {
    local command_text="$1"

    case "$command_text" in
        git|git\ *)
            echo "git"
            ;;
        ./interface/cli/kairos|./interface/cli/kairos\ *|kairos|kairos\ *)
            echo "kairos"
            ;;
        cd|cd\ *|ls|ls\ *|pwd|mkdir|mkdir\ *|rm|rm\ *|cp|cp\ *|mv|mv\ *|touch|touch\ *|find|find\ *|tree|tree\ *)
            echo "filesystem"
            ;;
        cat|cat\ *|less|less\ *|more|more\ *|head|head\ *|tail|tail\ *|grep|grep\ *|awk|awk\ *|sed|sed\ *|column|column\ *)
            echo "inspection"
            ;;
        nano|nano\ *|vim|vim\ *|vi|vi\ *|code|code\ *)
            echo "editor"
            ;;
        apt|apt\ *|apt-get|apt-get\ *|snap|snap\ *|dpkg|dpkg\ *)
            echo "package"
            ;;
        lxc|lxc\ *|docker|docker\ *|virsh|virsh\ *)
            echo "provider"
            ;;
        source|source\ *|chmod|chmod\ *|chown|chown\ *|export|export\ *)
            echo "shell"
            ;;
        *)
            echo "unknown"
            ;;
    esac
}

contain_terminal_record() {
    local command_text="$1"
    local exit_code="${2:-0}"
    local source_name="${3:-host-shell}"

    contain_events_init

    local category
    category="$(contain_terminal_category "$command_text")"

    printf "%s\t%s\t%s\t%s\t%s\t%s\t%s\n" \
        "$(contain_event_now)" \
        "${USER:-unknown}" \
        "$(pwd)" \
        "$command_text" \
        "$category" \
        "$exit_code" \
        "$source_name" \
        >> "$CONTAIN_TERMINAL_STREAM"

    return 0
}

contain_events_tail_stream() {
    local stream_path="$1"
    local limit="${2:-20}"

    contain_events_init

    if [ ! -f "$stream_path" ]; then
        echo "Missing stream: $stream_path"
        return 1
    fi

    {
        head -n 1 "$stream_path"
        tail -n "$limit" "$stream_path" | awk -F '\t' 'NR == 1 && $1 == "timestamp" { next } { print }'
    } | column -t -s $'\t'
}

contain_events_tail() {
    local limit="${1:-20}"
    contain_events_tail_stream "$CONTAIN_OPERATION_STREAM" "$limit"
}

contain_events_show_group() {
    local group="${1:-operations}"
    local limit="${2:-20}"

    contain_events_init

    case "$group" in
        operations)
            contain_events_tail_stream "$CONTAIN_OPERATION_STREAM" "$limit"
            ;;
        terminal)
            contain_events_tail_stream "$CONTAIN_TERMINAL_STREAM" "$limit"
            ;;
        passes|pass)
            contain_events_tail_stream "$CONTAIN_PASS_STREAM" "$limit"
            ;;
        warnings|warning)
            contain_events_tail_stream "$CONTAIN_WARNING_STREAM" "$limit"
            ;;
        errors|error)
            contain_events_tail_stream "$CONTAIN_ERROR_STREAM" "$limit"
            ;;
        audit)
            contain_events_tail_stream "$CONTAIN_AUDIT_STREAM" "$limit"
            ;;
        trace)
            contain_events_tail_stream "$CONTAIN_TRACE_STREAM" "$limit"
            ;;
        *)
            echo "Unknown event group: $group"
            echo
            echo "Known groups:"
            echo "  operations"
            echo "  terminal"
            echo "  passes"
            echo "  warnings"
            echo "  errors"
            echo "  audit"
            echo "  trace"
            return 1
            ;;
    esac
}
