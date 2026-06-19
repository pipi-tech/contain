#!/usr/bin/env bash

set -u

CONTAIN_INSTALL_ROOT="$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" 2>/dev/null && pwd)"
CONTAIN_INSTALL_MODE="prompt"
CONTAIN_INSTALL_YES="false"
CONTAIN_INSTALL_DRY_RUN="false"
CONTAIN_INSTALL_INTERACTIVE="false"

contain_install_usage() {
    cat <<'HELP'
contain setup

Usage:
  bash install.sh [--mode shell|path] [--yes] [--dry-run]

Modes:
  shell  Add the contain lazy loader to the current user's shell profile.
  path   Link contain into ~/.local/bin and add that directory to the profile
         when it is not already on PATH.

Options:
  --yes      Apply the selected mode without a second confirmation prompt.
  --dry-run  Print the plan without changing the profile, PATH, or launcher.
  --help     Show this help message.
HELP
}

contain_install_parse_args() {
    while [ "$#" -gt 0 ]; do
        case "$1" in
            --mode)
                [ "$#" -ge 2 ] || { echo "contain init: --mode requires shell or path" >&2; return 1; }
                CONTAIN_INSTALL_MODE="$2"
                shift 2
                ;;
            --mode=*)
                CONTAIN_INSTALL_MODE="${1#--mode=}"
                shift
                ;;
            --yes|-y)
                CONTAIN_INSTALL_YES="true"
                shift
                ;;
            --dry-run)
                CONTAIN_INSTALL_DRY_RUN="true"
                shift
                ;;
            --help|-h)
                contain_install_usage
                exit 0
                ;;
            *)
                echo "contain init: unknown argument: $1" >&2
                contain_install_usage >&2
                return 1
                ;;
        esac
    done

    case "$CONTAIN_INSTALL_MODE" in
        prompt|shell|path) ;;
        *)
            echo "contain init: invalid mode '$CONTAIN_INSTALL_MODE' (expected shell or path)" >&2
            return 1
            ;;
    esac
}

contain_install_profile_path() {
    if [ -n "${CONTAIN_PROFILE_PATH:-}" ]; then
        printf '%s\n' "$CONTAIN_PROFILE_PATH"
        return
    fi

    case "${SHELL:-}" in
        */zsh)  printf '%s\n' "$HOME/.zshrc" ;;
        */bash) printf '%s\n' "$HOME/.bashrc" ;;
        *)      printf '%s\n' "$HOME/.profile" ;;
    esac
}

contain_install_choose_mode() {
    [ "$CONTAIN_INSTALL_MODE" = "prompt" ] || return 0
    CONTAIN_INSTALL_INTERACTIVE="true"

    echo "Persistence model:"
    echo "  1) shell  Add one inspectable lazy-loader line to your shell profile."
    echo "  2) path   Make the contain launcher available through ~/.local/bin."
    echo "  q) cancel"
    printf "Select [1/2/q]: "
    IFS= read -r answer

    case "$answer" in
        1|shell) CONTAIN_INSTALL_MODE="shell" ;;
        2|path)  CONTAIN_INSTALL_MODE="path" ;;
        *)
            echo "contain setup cancelled."
            return 2
            ;;
    esac
}

contain_install_confirm() {
    [ "$CONTAIN_INSTALL_DRY_RUN" = "false" ] || return 0
    [ "$CONTAIN_INSTALL_YES" = "false" ] || return 0

    printf "Apply this %s setup? [y/N]: " "$CONTAIN_INSTALL_MODE"
    IFS= read -r answer
    case "$answer" in
        y|Y|yes|YES) return 0 ;;
        *)
            echo "contain setup cancelled."
            return 2
            ;;
    esac
}

contain_install_require_files() {
    local missing="false"
    local rel

    for rel in \
        bin/contain \
        shell/contain.sh \
        lib/core/loader/loader.sh \
        lib/core/plugins/loader.sh \
        lib/core/plugins/invoke.sh; do
        if [ -f "$CONTAIN_INSTALL_ROOT/$rel" ]; then
            printf '[ok]   %s\n' "$rel"
        else
            printf '[MISS] %s\n' "$rel"
            missing="true"
        fi
    done

    [ "$missing" = "false" ] || return 1
}

contain_install_append_line() {
    local profile_path="$1"
    local line="$2"

    if [ -f "$profile_path" ] && grep -Fqx "$line" "$profile_path"; then
        printf '[ok]   profile already contains: %s\n' "$line"
        return 0
    fi

    if [ "$CONTAIN_INSTALL_DRY_RUN" = "true" ]; then
        printf '[plan] append to %s:\n' "$profile_path"
        printf '       %s\n' "$line"
        return 0
    fi

    if ! mkdir -p "$(dirname -- "$profile_path")"; then
        echo "contain init: could not create profile directory for $profile_path" >&2
        return 1
    fi
    if ! printf '\n%s\n' "$line" >> "$profile_path"; then
        echo "contain init: could not update profile: $profile_path" >&2
        return 1
    fi
    printf '[ok]   updated %s\n' "$profile_path"
}

contain_install_shell() {
    local profile_path
    local loader_line

    profile_path="$(contain_install_profile_path)"
    loader_line=". \"$CONTAIN_INSTALL_ROOT/shell/contain.sh\""

    echo "Shell setup plan:"
    echo "  profile: $profile_path"
    echo "  loader:  $CONTAIN_INSTALL_ROOT/shell/contain.sh"
    echo "  undo:    remove the contain loader line from $profile_path"
    echo

    contain_install_confirm || return "$?"
    contain_install_append_line "$profile_path" "$loader_line"
}

contain_install_path() {
    local profile_path
    local bin_dir="$HOME/.local/bin"
    local launcher="$HOME/.local/bin/contain"
    local source="$CONTAIN_INSTALL_ROOT/bin/contain"
    local path_line='export PATH="$HOME/.local/bin:$PATH"'
    local existing_target=""
    local launcher_ready="false"

    profile_path="$(contain_install_profile_path)"

    echo "PATH setup plan:"
    echo "  launcher: $launcher -> $source"
    echo "  profile:  $profile_path (only if ~/.local/bin is not already on PATH)"
    echo "  undo:     remove $launcher and the added PATH line, if present"
    echo

    contain_install_confirm || return "$?"

    if [ -L "$launcher" ]; then
        existing_target="$(readlink "$launcher")"
        if [ "$existing_target" = "$source" ]; then
            launcher_ready="true"
            printf '[ok]   launcher already points to %s\n' "$source"
        else
            echo "contain init: refusing to replace existing symlink: $launcher -> $existing_target" >&2
            return 1
        fi
    elif [ -e "$launcher" ]; then
        echo "contain init: refusing to replace existing non-symlink: $launcher" >&2
        return 1
    fi

    if [ "$launcher_ready" = "true" ]; then
        :
    elif [ "$CONTAIN_INSTALL_DRY_RUN" = "true" ]; then
        printf '[plan] link %s -> %s\n' "$launcher" "$source"
    else
        if ! mkdir -p "$bin_dir"; then
            echo "contain init: could not create launcher directory: $bin_dir" >&2
            return 1
        fi
        if ! ln -s "$source" "$launcher"; then
            echo "contain init: could not create launcher: $launcher" >&2
            return 1
        fi
        printf '[ok]   linked %s -> %s\n' "$launcher" "$source"
    fi

    case ":$PATH:" in
        *":$bin_dir:"*) printf '[ok]   %s is already on PATH\n' "$bin_dir" ;;
        *) contain_install_append_line "$profile_path" "$path_line" ;;
    esac
}

contain_install_verify() {
    echo
    echo "Verification:"
    "$CONTAIN_INSTALL_ROOT/bin/contain" version || return 1
    "$CONTAIN_INSTALL_ROOT/bin/contain" check || return 1
}

contain_install_main() {
    contain_install_parse_args "$@" || return 1

    echo "contain POSIX install/verify"
    echo "  repo: $CONTAIN_INSTALL_ROOT"
    echo

    contain_install_require_files || return 1
    echo

    contain_install_choose_mode
    case "$?" in
        0) ;;
        2) return 0 ;;
        *) return 1 ;;
    esac

    case "$CONTAIN_INSTALL_MODE" in
        shell) contain_install_shell || return "$?" ;;
        path)  contain_install_path || return "$?" ;;
    esac

    contain_install_verify || return 1

    echo
    echo "contain setup complete. Restart the shell or reload its profile."

    if [ "$CONTAIN_INSTALL_INTERACTIVE" = "true" ] && [ "$CONTAIN_INSTALL_DRY_RUN" = "false" ]; then
        echo
        echo "Discovery is separately authorized from setup."
        "$CONTAIN_INSTALL_ROOT/bin/contain" discover breadth
    fi
}

contain_install_main "$@"
