#!/usr/bin/env bash

CONTAIN_DISCOVERY_HEADER=$'observed_at\thost\tos\tscope\tengine\ttarget\tparent_target\tlayer\tcapability\tavailability\tpermission\tversion\tevidence'

contain_discovery_os() {
    case "$(uname -s 2>/dev/null)" in
        Linux*) echo "linux" ;;
        Darwin*) echo "macos" ;;
        MINGW*|MSYS*|CYGWIN*) echo "windows-posix" ;;
        *) echo "unknown" ;;
    esac
}

contain_discovery_dir() {
    local os_name
    os_name="$(contain_discovery_os)"
    printf '%s\n' "${CONTAIN_DISCOVERY_DIR:-$CONTAIN_DATA_DIR/registry/$os_name/discovery}"
}

contain_discovery_field() {
    printf '%s' "${1:-}" | tr '\t\r\n' '   '
}

contain_discovery_timestamp() {
    date -u +"%Y-%m-%dT%H:%M:%SZ"
}

contain_discovery_host() {
    hostname 2>/dev/null || uname -n
}

contain_discovery_write_record() {
    local file_path="$1"
    shift
    local line=""
    local separator=""
    local value
    for value in "$@"; do
        line+="$separator$(contain_discovery_field "$value")"
        separator=$'\t'
    done
    if ! printf '%s\n' "$line" >> "$file_path"; then
        echo "contain discover: could not write registry: $file_path" >&2
        return 1
    fi
}

contain_discovery_new_file() {
    local kind="$1"
    local directory
    directory="$(contain_discovery_dir)"
    if ! mkdir -p "$directory"; then
        echo "contain discover: could not create registry directory: $directory" >&2
        return 1
    fi
    if ! printf '%s\n' "$CONTAIN_DISCOVERY_HEADER" > "$directory/$kind.tsv"; then
        echo "contain discover: could not initialize registry: $directory/$kind.tsv" >&2
        return 1
    fi
    printf '%s\n' "$directory/$kind.tsv"
}

contain_discovery_confirm() {
    local prompt="$1"
    local approved="$2"

    [ "$approved" = "true" ] && return 0
    printf '%s [y/N]: ' "$prompt"
    local answer
    IFS= read -r answer
    case "$answer" in
        y|Y|yes|YES) return 0 ;;
        *) return 1 ;;
    esac
}

contain_discovery_require_linux() {
    local os_name
    os_name="$(contain_discovery_os)"
    case "$os_name" in
        linux) return 0 ;;
        windows-posix)
            echo "contain discover: use the Windows PowerShell runtime for Windows engine discovery" >&2
            return 1
            ;;
        macos)
            echo "contain discover: macOS runtime discovery is cataloged but not implemented" >&2
            return 1
            ;;
        *)
            echo "contain discover: unsupported host OS" >&2
            return 1
            ;;
    esac
}

contain_discovery_linux_catalog() {
    cat <<'CATALOG'
virsh|3|command|virsh|true
proxmox|4|proxmox|pvesh|true
docker|2|command|docker|true
podman|2|command|podman|true
containerd|2|command|nerdctl|false
crio|2|command|crictl|false
lxc|2|command|lxc-ls|false
incus|2|command|incus|false
lxd|2|command|lxc|false
systemd-nspawn|2|command|machinectl|false
firecracker|2|command|firecracker|false
kata|2|command|kata-runtime|false
gvisor|2|command|runsc|false
xen|3|command|xl|false
virtualbox|3|command|VBoxManage|false
vmware|3|command|vmrun|false
qemu|3|command|qemu-system-x86_64|false
multipass|3|command|multipass|false
apptainer|2|command|apptainer|false
bubblewrap|1|command|bwrap|false
chroot|1|command|chroot|false
wasm|1|command|wasmtime|false
hyperv|3|unsupported|Windows host required|false
wsl|2|unsupported|Windows host required|false
CATALOG
}

contain_discovery_linux_probe() {
    local engine="$1"
    local level="$2"
    local kind="$3"
    local indicator="$4"
    local depth="$5"
    local availability="unknown"
    local permission="not-required"
    local evidence=""

    case "$kind" in
        command)
            if command -v "$indicator" >/dev/null 2>&1; then
                availability="available"
                [ "$depth" = "true" ] && permission="required-for-depth"
                evidence="command:$(command -v "$indicator")"
            else
                availability="missing-installable"
                evidence="command-missing:$indicator"
            fi
            ;;
        proxmox)
            if command -v pvesh >/dev/null 2>&1; then
                availability="available"
                permission="required-for-depth"
                evidence="command:$(command -v pvesh)"
            elif [ -n "${CONTAIN_PROXMOX_HOST:-}" ]; then
                availability="unknown"
                permission="required-for-depth"
                evidence="remote-configured:${CONTAIN_PROXMOX_HOST}"
            else
                availability="missing-installable"
                evidence="command-missing:pvesh; remote-not-configured"
            fi
            ;;
        unsupported)
            availability="unsupported"
            evidence="$indicator"
            ;;
    esac

    printf '%s|%s|%s|%s|%s|%s\n' "$engine" "$level" "$availability" "$permission" "$evidence" "$depth"
}

contain_discovery_print_engines() {
    local file_path="$1"
    printf "  %-20s %-6s %-22s %-20s %s\n" "engine" "level" "availability" "permission" "evidence"
    printf "  %-20s %-6s %-22s %-20s %s\n" "--------------------" "------" "----------------------" "--------------------" "----------------------------"
    awk -F '\t' 'NR > 1 { printf "  %-20s %-6s %-22s %-20s %s\n", $5, $8, $10, $11, $13 }' "$file_path"
}

contain_discovery_print_targets() {
    local file_path="$1"
    if [ ! -f "$file_path" ] || [ "$(wc -l < "$file_path")" -le 1 ]; then
        echo "  no targets found"
        return 0
    fi
    printf "  %-14s %-28s %-18s %-10s %s\n" "engine" "target" "availability" "version" "evidence"
    printf "  %-14s %-28s %-18s %-10s %s\n" "--------------" "----------------------------" "------------------" "----------" "------------------------"
    awk -F '\t' 'NR > 1 { printf "  %-14s %-28s %-18s %-10s %s\n", $5, $6, $10, $12, $13 }' "$file_path"
}

contain_discovery_breadth() {
    local approved="$1"
    local dry_run="$2"

    contain_discovery_require_linux || return 1

    echo "contain discover breadth (Linux)"
    echo
    echo "Plan: inspect local command presence and configured adapter names."
    echo "Boundary: no workload enumeration, remote connection, or mutation."
    echo

    if [ "$dry_run" = "true" ]; then
        local row engine level kind indicator depth
        while IFS='|' read -r engine level kind indicator depth; do
            printf "  [plan] %-20s %s:%s\n" "$engine" "$kind" "$indicator"
        done < <(contain_discovery_linux_catalog)
        return 0
    fi

    if ! contain_discovery_confirm "Allow read-only breadth discovery?" "$approved"; then
        echo "contain discovery cancelled; no breadth probes were run."
        return 0
    fi

    local file_path
    file_path="$(contain_discovery_new_file engines)" || return 1
    local probe engine level availability permission evidence depth
    local -a depth_engines=()
    while IFS='|' read -r engine level availability permission evidence depth; do
        contain_discovery_write_record "$file_path" \
            "$(contain_discovery_timestamp)" "$(contain_discovery_host)" "linux" \
            "engine" "$engine" "" "" "$level" "discover-breadth" \
            "$availability" "$permission" "" "$evidence" || return 1
        if [ "$availability" = "available" ] && [ "$depth" = "true" ]; then
            depth_engines+=("$engine")
        fi
    done < <(
        while IFS='|' read -r engine level kind indicator depth; do
            contain_discovery_linux_probe "$engine" "$level" "$kind" "$indicator" "$depth"
        done < <(contain_discovery_linux_catalog)
    )

    contain_discovery_print_engines "$file_path"
    echo
    echo "  recorded: $file_path"

    if [ "$approved" = "false" ]; then
        for engine in "${depth_engines[@]}"; do
            printf "Inspect targets for engine '%s'? [y/N]: " "$engine"
            local answer
            IFS= read -r answer
            case "$answer" in
                y|Y|yes|YES)
                    echo
                    contain_discovery_depth "$engine" "true" "false" || \
                        echo "  depth discovery for '$engine' failed"
                    ;;
            esac
        done
    fi

    return 0
}

contain_discovery_record_depth_error() {
    local file_path="$1"
    local engine="$2"
    local availability="$3"
    local permission="$4"
    local evidence="$5"
    contain_discovery_write_record "$file_path" \
        "$(contain_discovery_timestamp)" "$(contain_discovery_host)" "linux" \
        "target" "$engine" "" "$engine" "" "discover-depth" \
        "$availability" "$permission" "" "$evidence" || return 1
}

contain_discovery_depth_virsh() {
    local file_path="$1"
    local uri="${CONTAIN_VIRSH_URI:-qemu:///system}"
    local output
    if ! output="$(virsh -c "$uri" list --all --name 2>&1)"; then
        contain_discovery_record_depth_error "$file_path" "virsh" "error" "granted" "virsh list failed: $output"
        return 1
    fi

    local target state
    while IFS= read -r target; do
        [ -n "$target" ] || continue
        state="$(virsh -c "$uri" domstate "$target" 2>/dev/null || echo unknown)"
        contain_discovery_write_record "$file_path" \
            "$(contain_discovery_timestamp)" "$(contain_discovery_host)" "linux" \
            "target" "virsh" "$target" "virsh" "3" "discover-depth" \
            "available" "granted" "" "virsh; uri=$uri; state=$state" || return 1
    done <<< "$output"
}

contain_discovery_depth_container_cli() {
    local file_path="$1"
    local engine="$2"
    local output
    if ! output="$("$engine" ps -a --format '{{.Names}}\t{{.Image}}\t{{.State}}\t{{.Status}}' 2>&1)"; then
        contain_discovery_record_depth_error "$file_path" "$engine" "error" "granted" "$engine ps failed: $output"
        return 1
    fi

    local target image state status
    while IFS=$'\t' read -r target image state status; do
        [ -n "$target" ] || continue
        contain_discovery_write_record "$file_path" \
            "$(contain_discovery_timestamp)" "$(contain_discovery_host)" "linux" \
            "target" "$engine" "$target" "$engine" "2" "discover-depth" \
            "available" "granted" "$image" "$engine ps -a; state=$state; status=$status" || return 1
    done <<< "$output"
}

contain_discovery_depth_proxmox() {
    local file_path="$1"
    local engine_file="$CONTAIN_ROOT/lib/plugins/engine/proxmox.sh"
    local output
    if [ ! -f "$engine_file" ]; then
        contain_discovery_record_depth_error "$file_path" "proxmox" "error" "granted" "adapter missing"
        return 1
    fi
    if ! command -v jq >/dev/null 2>&1; then
        contain_discovery_record_depth_error "$file_path" "proxmox" "error" "granted" "jq required for structured Proxmox discovery"
        return 1
    fi
    # shellcheck source=/dev/null
    source "$engine_file"
    if ! output="$(_contain_proxmox_run pvesh get /cluster/resources --type vm --output-format json 2>&1)"; then
        contain_discovery_record_depth_error "$file_path" "proxmox" "error" "granted" "pvesh query failed: $output"
        return 1
    fi

    local row target type status node
    while IFS=$'\t' read -r target type status node; do
        [ -n "$target" ] || continue
        contain_discovery_write_record "$file_path" \
            "$(contain_discovery_timestamp)" "$(contain_discovery_host)" "linux" \
            "target" "proxmox" "$target" "proxmox" "4" "discover-depth" \
            "available" "granted" "$type" "pvesh; node=$node; state=$status" || return 1
    done < <(printf '%s\n' "$output" | jq -r '.[] | [.vmid, .type, .status, .node] | @tsv')
}

contain_discovery_depth() {
    local engine="$1"
    local approved="$2"
    local dry_run="$3"

    contain_discovery_require_linux || return 1

    case "$engine" in
        virsh|proxmox|docker|podman) ;;
        *)
            echo "contain discover: depth adapter not implemented for engine '$engine'" >&2
            return 1
            ;;
    esac

    echo "contain discover engine $engine (Linux)"
    echo
    echo "Plan: enumerate read-only target identity and state through $engine."
    echo "Boundary: no enter, start, stop, snapshot, import, export, or mutation."
    echo

    if [ "$dry_run" = "true" ]; then
        echo "  [plan] enumerate targets through engine '$engine'"
        return 0
    fi

    if ! contain_discovery_confirm "Allow read-only depth discovery for '$engine'?" "$approved"; then
        echo "contain discovery cancelled; engine '$engine' was not inspected."
        return 0
    fi

    local file_path
    file_path="$(contain_discovery_new_file targets)" || return 1
    local result=0
    case "$engine" in
        virsh) contain_discovery_depth_virsh "$file_path" || result=1 ;;
        proxmox) contain_discovery_depth_proxmox "$file_path" || result=1 ;;
        docker|podman) contain_discovery_depth_container_cli "$file_path" "$engine" || result=1 ;;
    esac

    contain_discovery_print_targets "$file_path"
    echo
    echo "  recorded: $file_path"
    return "$result"
}

contain_discovery_show() {
    contain_discovery_require_linux || return 1

    local directory engines targets
    directory="$(contain_discovery_dir)"
    engines="$directory/engines.tsv"
    targets="$directory/targets.tsv"

    echo "contain discover show (Linux)"
    echo
    echo "Engines:"
    if [ -f "$engines" ]; then
        contain_discovery_print_engines "$engines"
    else
        echo "  no breadth observations recorded"
    fi
    echo
    echo "Targets:"
    contain_discovery_print_targets "$targets"
    echo
}

contain_discovery_parse_flags() {
    CONTAIN_DISCOVERY_APPROVED="false"
    CONTAIN_DISCOVERY_DRY_RUN="false"
    while [ "$#" -gt 0 ]; do
        case "$1" in
            --yes|-y) CONTAIN_DISCOVERY_APPROVED="true" ;;
            --dry-run) CONTAIN_DISCOVERY_DRY_RUN="true" ;;
            *) echo "contain discover: unknown argument: $1" >&2; return 1 ;;
        esac
        shift
    done
}

contain_discover_run() {
    local action="${1:-breadth}"
    [ "$#" -eq 0 ] || shift

    case "$action" in
        breadth)
            contain_discovery_parse_flags "$@" || return 1
            contain_discovery_breadth "$CONTAIN_DISCOVERY_APPROVED" "$CONTAIN_DISCOVERY_DRY_RUN"
            ;;
        engine)
            local engine="${1:-}"
            [ -n "$engine" ] || { echo "contain discover: missing required argument <engine>" >&2; return 1; }
            shift
            contain_discovery_parse_flags "$@" || return 1
            contain_discovery_depth "$engine" "$CONTAIN_DISCOVERY_APPROVED" "$CONTAIN_DISCOVERY_DRY_RUN"
            ;;
        show)
            [ "$#" -eq 0 ] || { echo "contain discover: show takes no arguments" >&2; return 1; }
            contain_discovery_show
            ;;
        help|-h|--help)
            cat <<'HELP'
Usage:
  contain discover breadth [--yes] [--dry-run]
  contain discover engine <engine> [--yes] [--dry-run]
  contain discover show
HELP
            ;;
        *)
            echo "contain discover: unknown action '$action'" >&2
            return 1
            ;;
    esac
}
