#!/usr/bin/env bash
# ==============================================================================
# Contain Block
# ==============================================================================
# name: logic.core.timing
# type: core
# layer: logic/core/timing
# purpose: Records and displays Contain operation, architectural, worker, and summary timing.
# inputs:
#   - CONTAIN_ROOT
#   - CONTAIN_DATA_DIR
# outputs:
#   - data/timing/operation/operations.tsv
#   - data/timing/architectural/architecture.tsv
#   - data/timing/workers/workers.tsv
#   - data/timing/summaries/summary.tsv
# commands:
#   - internal timing helper functions
#   - internal timing display functions
# events:
#   emits:
#     - timing.logger.loaded
# parallel_safe: false
# mutates_state: true
# notes:
#   Events explain what happened.
#   Timing explains how long each phase took.
#
#   Operation timing tracks user-facing command phases.
#   Architectural timing tracks Contain internals like load, registry, plugins.
#   Worker timing is reserved for xargs/parallel workers.
#   Summary timing aggregates completed operation records.
#
#   Display helpers expose timing streams to the CLI without making the CLI
#   parse TSV files directly.
# ==============================================================================

contain_timing_init() {
    CONTAIN_TIMING_DIR="$CONTAIN_DATA_DIR/timing"

    CONTAIN_TIMING_OPERATION_DIR="$CONTAIN_TIMING_DIR/operation"
    CONTAIN_TIMING_ARCHITECTURAL_DIR="$CONTAIN_TIMING_DIR/architectural"
    CONTAIN_TIMING_WORKERS_DIR="$CONTAIN_TIMING_DIR/workers"
    CONTAIN_TIMING_SUMMARIES_DIR="$CONTAIN_TIMING_DIR/summaries"

    CONTAIN_TIMING_OPERATION_STREAM="$CONTAIN_TIMING_OPERATION_DIR/operations.tsv"
    CONTAIN_TIMING_ARCHITECTURAL_STREAM="$CONTAIN_TIMING_ARCHITECTURAL_DIR/architecture.tsv"
    CONTAIN_TIMING_WORKERS_STREAM="$CONTAIN_TIMING_WORKERS_DIR/workers.tsv"
    CONTAIN_TIMING_SUMMARY_STREAM="$CONTAIN_TIMING_SUMMARIES_DIR/summary.tsv"

    export CONTAIN_TIMING_DIR
    export CONTAIN_TIMING_OPERATION_DIR
    export CONTAIN_TIMING_ARCHITECTURAL_DIR
    export CONTAIN_TIMING_WORKERS_DIR
    export CONTAIN_TIMING_SUMMARIES_DIR

    export CONTAIN_TIMING_OPERATION_STREAM
    export CONTAIN_TIMING_ARCHITECTURAL_STREAM
    export CONTAIN_TIMING_WORKERS_STREAM
    export CONTAIN_TIMING_SUMMARY_STREAM

    mkdir -p \
        "$CONTAIN_TIMING_OPERATION_DIR" \
        "$CONTAIN_TIMING_ARCHITECTURAL_DIR" \
        "$CONTAIN_TIMING_WORKERS_DIR" \
        "$CONTAIN_TIMING_SUMMARIES_DIR"

    contain_timing_ensure_operation_stream
    contain_timing_ensure_architectural_stream
    contain_timing_ensure_workers_stream
    contain_timing_ensure_summary_stream

    return 0
}

contain_timing_ensure_operation_stream() {
    if [ ! -f "$CONTAIN_TIMING_OPERATION_STREAM" ]; then
        printf "timing_id\toperation_id\tphase\tcommand\tstarted_at\tended_at\tduration_ms\tmode\tlayer\tdetail\n" \
            > "$CONTAIN_TIMING_OPERATION_STREAM"
    fi

    return 0
}

contain_timing_ensure_architectural_stream() {
    if [ ! -f "$CONTAIN_TIMING_ARCHITECTURAL_STREAM" ]; then
        printf "timing_id\toperation_id\tphase\tcommand\tstarted_at\tended_at\tduration_ms\tmode\tlayer\tdetail\n" \
            > "$CONTAIN_TIMING_ARCHITECTURAL_STREAM"
    fi

    return 0
}

contain_timing_ensure_workers_stream() {
    if [ ! -f "$CONTAIN_TIMING_WORKERS_STREAM" ]; then
        printf "timing_id\toperation_id\tworker_id\tphase\tcommand\tstarted_at\tended_at\tduration_ms\tmode\tlayer\tdetail\n" \
            > "$CONTAIN_TIMING_WORKERS_STREAM"
    fi

    return 0
}

contain_timing_ensure_summary_stream() {
    if [ ! -f "$CONTAIN_TIMING_SUMMARY_STREAM" ]; then
        printf "summary_id\toperation_id\tcommand\ttotal_duration_ms\tphase_count\tstarted_at\tended_at\tdetail\n" \
            > "$CONTAIN_TIMING_SUMMARY_STREAM"
    fi

    return 0
}

contain_timing_now_iso() {
    date +"%Y-%m-%dT%H:%M:%S%z"
}

contain_timing_now_ms() {
    date +%s%3N
}

contain_timing_id() {
    local prefix="${1:-timing}"
    printf "%s-%s-%s\n" "$prefix" "$(date +%Y%m%d%H%M%S)" "$$"
}

contain_timing_duration_ms() {
    local started_ms="$1"
    local ended_ms="$2"

    echo $((ended_ms - started_ms))
}

contain_timing_write_operation() {
    local operation_id="${1:-unknown-operation}"
    local phase="${2:-unknown-phase}"
    local command_name="${3:-unknown-command}"
    local started_at="${4:-}"
    local ended_at="${5:-}"
    local duration_ms="${6:-0}"
    local mode="${7:-sequential}"
    local layer="${8:-logic}"
    local detail="${9:-}"

    contain_timing_init

    printf "%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\n" \
        "$(contain_timing_id operation)" \
        "$operation_id" \
        "$phase" \
        "$command_name" \
        "$started_at" \
        "$ended_at" \
        "$duration_ms" \
        "$mode" \
        "$layer" \
        "$detail" \
        >> "$CONTAIN_TIMING_OPERATION_STREAM"

    return 0
}

contain_timing_write_architecture() {
    local operation_id="${1:-unknown-operation}"
    local phase="${2:-unknown-phase}"
    local command_name="${3:-unknown-command}"
    local started_at="${4:-}"
    local ended_at="${5:-}"
    local duration_ms="${6:-0}"
    local mode="${7:-sequential}"
    local layer="${8:-logic}"
    local detail="${9:-}"

    contain_timing_init

    printf "%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\n" \
        "$(contain_timing_id architecture)" \
        "$operation_id" \
        "$phase" \
        "$command_name" \
        "$started_at" \
        "$ended_at" \
        "$duration_ms" \
        "$mode" \
        "$layer" \
        "$detail" \
        >> "$CONTAIN_TIMING_ARCHITECTURAL_STREAM"

    return 0
}

contain_timing_write_worker() {
    local operation_id="${1:-unknown-operation}"
    local worker_id="${2:-worker-unknown}"
    local phase="${3:-unknown-phase}"
    local command_name="${4:-unknown-command}"
    local started_at="${5:-}"
    local ended_at="${6:-}"
    local duration_ms="${7:-0}"
    local mode="${8:-worker}"
    local layer="${9:-logic}"
    local detail="${10:-}"

    contain_timing_init

    printf "%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\n" \
        "$(contain_timing_id worker)" \
        "$operation_id" \
        "$worker_id" \
        "$phase" \
        "$command_name" \
        "$started_at" \
        "$ended_at" \
        "$duration_ms" \
        "$mode" \
        "$layer" \
        "$detail" \
        >> "$CONTAIN_TIMING_WORKERS_STREAM"

    return 0
}

contain_timing_write_summary() {
    local operation_id="${1:-unknown-operation}"
    local command_name="${2:-unknown-command}"
    local total_duration_ms="${3:-0}"
    local phase_count="${4:-0}"
    local started_at="${5:-}"
    local ended_at="${6:-}"
    local detail="${7:-}"

    contain_timing_init

    printf "%s\t%s\t%s\t%s\t%s\t%s\t%s\t%s\n" \
        "$(contain_timing_id summary)" \
        "$operation_id" \
        "$command_name" \
        "$total_duration_ms" \
        "$phase_count" \
        "$started_at" \
        "$ended_at" \
        "$detail" \
        >> "$CONTAIN_TIMING_SUMMARY_STREAM"

    return 0
}

contain_timing_tail_stream() {
    local stream_path="$1"
    local limit="${2:-20}"

    contain_timing_init

    if [ ! -f "$stream_path" ]; then
        echo "Missing timing stream: $stream_path"
        return 1
    fi

    {
        head -n 1 "$stream_path"
        tail -n "$limit" "$stream_path" | awk -F '\t' 'NR == 1 && $1 ~ /^(timing_id|summary_id)$/ { next } { print }'
    } | column -t -s $'\t'

    return 0
}

contain_timing_show_group() {
    local group="${1:-operation}"
    local limit="${2:-20}"

    contain_timing_init

    case "$group" in
        operation|operations)
            contain_timing_tail_stream "$CONTAIN_TIMING_OPERATION_STREAM" "$limit"
            ;;
        architectural|architecture)
            contain_timing_tail_stream "$CONTAIN_TIMING_ARCHITECTURAL_STREAM" "$limit"
            ;;
        workers|worker)
            contain_timing_tail_stream "$CONTAIN_TIMING_WORKERS_STREAM" "$limit"
            ;;
        summary|summaries)
            contain_timing_tail_stream "$CONTAIN_TIMING_SUMMARY_STREAM" "$limit"
            ;;
        *)
            echo "Unknown timing group: $group" >&2
            echo "Available groups:" >&2
            echo "  operation" >&2
            echo "  architectural" >&2
            echo "  workers" >&2
            echo "  summary" >&2
            return 1
            ;;
    esac

    return 0
}
