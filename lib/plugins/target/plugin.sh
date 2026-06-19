#!/usr/bin/env bash

contain_target_confirm() {
    local prompt="$1"
    local approved="$2"
    [ "$approved" = "true" ] && return 0
    printf '%s [y/N]: ' "$prompt"
    local answer
    IFS= read -r answer
    case "$answer" in y|Y|yes|YES) return 0 ;; *) return 1 ;; esac
}

contain_target_create_command() {
    local action="$1"
    local name="$2"
    shift 2
    local approved="false"
    local dry_run="false"
    local source_kind="empty"
    [ "$action" = "adopt" ] && source_kind="discovered"
    local -a helper_args=("$name" "--source-kind" "$source_kind")

    while [ "$#" -gt 0 ]; do
        case "$1" in
            --yes|-y) approved="true"; shift ;;
            --dry-run) dry_run="true"; shift ;;
            --engine|--source|--source-kind|--origin|--trust|--level|--protection|--attachment|--history-root|--parent-node)
                [ "$#" -ge 2 ] || { echo "contain target: $1 requires a value" >&2; return 1; }
                helper_args+=("$1" "$2")
                shift 2
                ;;
            --quarantine)
                helper_args+=("--quarantine")
                if [ "$#" -ge 2 ] && [[ "$2" != --* ]]; then helper_args+=("$2"); shift 2; else shift; fi
                ;;
            *) echo "contain target: unknown argument: $1" >&2; return 1 ;;
        esac
    done

    contain_target_run_helper plan "${helper_args[@]}" || return 1
    if [ "$dry_run" = "true" ]; then
        echo "  dry-run: no target files were written"
        return 0
    fi
    if ! contain_target_confirm "Create immutable target '$name'?" "$approved"; then
        echo "contain target creation cancelled."
        return 0
    fi
    contain_target_run_helper create "${helper_args[@]}"
}

contain_target_state_command() {
    local action="$1"
    local name="$2"
    shift 2
    local approved="false"
    local -a reason=()
    while [ "$#" -gt 0 ]; do
        case "$1" in --yes|-y) approved="true" ;; *) reason+=("$1") ;; esac
        shift
    done
    if [[ "$action" =~ ^(release|retire|detach)$ ]] && ! contain_target_confirm "$action target '$name'?" "$approved"; then
        echo "contain target $action cancelled."
        return 0
    fi
    contain_target_run_helper state "$action" "$name" "${reason[@]}"
}

contain_target_run() {
    local action="${1:-list}"
    [ "$#" -eq 0 ] || shift
    case "$action" in
        list) contain_target_run_helper list ;;
        create|adopt)
            local name="${1:-}"
            [ -n "$name" ] || { echo "Usage: contain target $action <name> [options]" >&2; return 1; }
            shift
            contain_target_create_command "$action" "$name" "$@"
            ;;
        status|check)
            local name="${1:-}"
            [ -n "$name" ] || { echo "Usage: contain target $action <name>" >&2; return 1; }
            contain_target_run_helper "$action" "$name"
            ;;
        quarantine|release|retire|detach)
            local name="${1:-}"
            [ -n "$name" ] || { echo "Usage: contain target $action <name>" >&2; return 1; }
            shift
            contain_target_state_command "$action" "$name" "$@"
            ;;
        help|-h|--help)
            echo "Usage: contain target <create|adopt|list|status|check|quarantine|release|detach|retire> [args]"
            ;;
        *) echo "contain target: unknown action '$action'" >&2; return 1 ;;
    esac
}

