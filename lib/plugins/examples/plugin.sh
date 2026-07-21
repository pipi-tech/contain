#!/usr/bin/env bash

contain_examples_document() {
    printf '%s\n' "$CONTAIN_ROOT/docs/examples/ordered-sets.md"
}

contain_examples_index() {
    local document
    document="$(contain_examples_document)"
    echo "contain cumulative ordered example sets"
    echo
    awk '
        /^<!-- INDEX:BEGIN -->$/ { show=1; next }
        /^<!-- INDEX:END -->$/ { exit }
        show { print }
    ' "$document"
    cat <<'USAGE'

  contain examples <1-13> [--verbose]
  contain examples levels --verbose
  contain examples devbox --verbose
  contain examples inventory --verbose
  contain examples request --verbose
  contain examples all --verbose
USAGE
}

contain_examples_set() {
    local id="$1"
    local document
    document="$(contain_examples_document)"
    awk -v marker="<!-- SET:${id} -->" '
        $0 == marker { show=1; next }
        show && /^<!-- SET:/ { exit }
        show { print }
    ' "$document"
}

contain_examples_inventory() {
    local document
    document="$(contain_examples_document)"
    awk '
        /^## Exhaustive current command inventory$/ { show=1 }
        show && /^## / && $0 != "## Exhaustive current command inventory" { exit }
        show { print }
    ' "$document"
}

contain_examples_run() {
    local selector=""
    local verbose="false"
    local argument
    for argument in "$@"; do
        case "$argument" in
            --verbose|-v) verbose="true" ;;
            *)
                if [ -n "$selector" ]; then
                    echo "contain examples: unexpected argument '$argument'" >&2
                    return 1
                fi
                selector="$argument"
                ;;
        esac
    done

    case "$selector" in
        ""|list|index|help|-h|--help)
            contain_examples_index
            return 0
            ;;
        all|full|ordered)
            if [ "$verbose" != "true" ]; then
                contain_examples_index
                echo
                echo "Use 'contain examples all --verbose' to print the full catalog."
                return 0
            fi
            cat "$(contain_examples_document)"
            return 0
            ;;
        inventory|commands)
            contain_examples_inventory
            return 0
            ;;
        request|handoff|prompt)
            cat "$CONTAIN_ROOT/docs/examples/request-order.md"
            return 0
            ;;
        levels) selector="10" ;;
        devbox|parallel) selector="13" ;;
    esac

    case "$selector" in
        ''|*[!0-9]*)
            echo "contain examples: unknown set '$selector'" >&2
            echo "Run 'contain examples' for the ordered index." >&2
            return 1
            ;;
    esac
    if [ "$selector" -lt 1 ] || [ "$selector" -gt 13 ]; then
        echo "contain examples: unknown set '$selector'" >&2
        return 1
    fi

    if [ "$verbose" = "true" ]; then
        echo "Status: RUNNABLE means implemented; PARTIAL is incomplete; ARCHITECTURE is not callable."
        echo
    fi
    local set_number id
    set_number=1
    while [ "$set_number" -le "$selector" ]; do
        id="$(printf '%02d' "$set_number")"
        contain_examples_set "$id"
        set_number=$((set_number + 1))
    done
}
