#!/usr/bin/env bash

contain_list_run() {
    local category="${1:-target}"
    if [ "$#" -gt 0 ]; then
        shift || true
    fi

    case "$category" in
        target|targets)
            contain_list_targets "$@"
            ;;
        engine|engines)
            contain_list_engines "$@"
            ;;
        snap|snaps)
            contain_list_snaps
            ;;
        plugin|plugins)
            contain_list_plugins_category
            ;;
        targetSession|targetSessions|session|sessions)
            contain_list_target_sessions
            ;;
        list|category|categories)
            contain_list_categories
            ;;
        *)
            echo "contain: unknown list category '$category'" >&2
            echo "Usage: contain list [target|engine|snap|plugin|targetSession|list]" >&2
            return 1
            ;;
    esac
}

contain_list_targets() {
    local backend="${CONTAIN_DEFAULT_BACKEND:-proxmox}"
    local engine_file="$CONTAIN_ROOT/lib/plugins/engine/${backend}.sh"

    if [ ! -f "$engine_file" ]; then
        echo "contain list: unknown backend: $backend" >&2
        return 1
    fi

    # shellcheck source=/dev/null
    source "$engine_file"

    "contain_${backend}_list"
}

contain_list_categories() {
    cat <<LIST
contain list categories

  category          purpose
  ---------------- --------------------------------------------
  target           Backend workloads; default for contain list
  engine           Backend adapters and availability
  snap             Recorded snapshot artifacts
  plugin           Loaded contain command plugins
  targetSession    Runtime session records
  list             List categories

LIST
}

contain_list_engines() {
    local default_backend="${CONTAIN_DEFAULT_BACKEND:-proxmox}"
    local verbose="false"

    case "${1:-}" in
        verbose|--verbose|-v)
            verbose="true"
            ;;
    esac

    echo "contain list engine"
    echo

    if [ "$verbose" = "true" ]; then
        printf "  %-14s %-8s %-5s %-10s %-6s %-8s %-8s %-8s %-8s %-8s %s\n" "engine" "os" "level" "status" "check" "list" "status" "start" "stop" "enter" "snap"
        printf "  %-14s %-8s %-5s %-10s %-6s %-8s %-8s %-8s %-8s %-8s %s\n" "--------------" "--------" "-----" "----------" "------" "--------" "--------" "--------" "--------" "--------" "--------"
    else
        printf "  %-14s %-8s %-5s %-10s %-8s %s\n" "engine" "os" "level" "status" "active" "file"
        printf "  %-14s %-8s %-5s %-10s %-8s %s\n" "--------------" "--------" "-----" "----------" "--------" "--------------------------------"
    fi

    local engine_file
    while IFS= read -r engine_file; do
        local engine_name
        local active="no"
        local status="planned"
        local level="2"

        engine_name="$(basename "$engine_file" .sh)"
        [ "$engine_name" = "$default_backend" ] && active="yes"
        if grep -q "contain_${engine_name}_list" "$engine_file"; then
            status="wired"
        fi
        case "$engine_name" in
            proxmox|virsh|firecracker) level="3" ;;
            wasm) level="1" ;;
            windows) level="2" ;;
        esac

        if [ "$verbose" = "true" ]; then
            printf "  %-14s %-8s %-5s %-10s %-6s %-8s %-8s %-8s %-8s %-8s %s\n" "$engine_name" "posix" "$level" "$status" "yes" "$status" "$status" "$status" "$status" "$status" "partial"
        elif [ "$status" = "wired" ]; then
            printf "  %-14s %-8s %-5s %-10s %-8s %s\n" "$engine_name" "posix" "$level" "$status" "$active" "${engine_file#$CONTAIN_ROOT/}"
        fi
    done < <(find "$CONTAIN_ROOT/lib/plugins/engine" -maxdepth 1 -name "*.sh" -type f | sort)

    echo
}

contain_list_snaps() {
    local snap_root="$CONTAIN_DATA_DIR/snaps"

    echo "contain list snap"
    echo

    if [ ! -d "$snap_root" ] || ! find "$snap_root" -type f -print -quit | grep -q .; then
        echo "  no snaps found"
        echo
        return 0
    fi

    printf "  %-10s %-24s %s\n" "engine" "target" "snap"
    printf "  %-10s %-24s %s\n" "----------" "------------------------" "--------------------------------"

    local snap_file
    while IFS= read -r snap_file; do
        local relative engine target snap_name
        relative="${snap_file#$snap_root/}"
        engine="${relative%%/*}"
        if [ "$relative" = "$engine" ]; then
            target="-"
        else
            local rest="${relative#*/}"
            target="${rest%%/*}"
            [ "$rest" = "$target" ] && target="-"
        fi
        snap_name="$(basename "$snap_file")"
        printf "  %-10s %-24s %s\n" "$engine" "$target" "$snap_name"
    done < <(find "$snap_root" -type f | sort)

    echo
}

contain_list_plugins_category() {
    echo "contain list plugin"
    echo
    contain_registry_list_plugins
    echo
}

contain_list_target_sessions() {
    local session_root="$CONTAIN_DATA_DIR/sessions"

    echo "contain list targetSession"
    echo

    if [ ! -d "$session_root" ] || ! find "$session_root" -type f -print -quit | grep -q .; then
        echo "  no target sessions recorded yet"
        echo
        return 0
    fi

    local session_file
    while IFS= read -r session_file; do
        echo "  ${session_file#$session_root/}"
    done < <(find "$session_root" -type f | sort)

    echo
}
