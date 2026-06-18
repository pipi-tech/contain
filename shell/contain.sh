#!/usr/bin/env sh
# Lazy loader for POSIX-like shells.
#
# Source this file from ~/.profile, ~/.bashrc, ~/.zshrc, or Termux shell config:
#   . "$HOME/tools/contain/shell/contain.sh"

if [ -n "${BASH_SOURCE:-}" ]; then
    _contain_loader_path="${BASH_SOURCE}"
else
    _contain_loader_path="$0"
fi

_contain_loader_dir="$(CDPATH= cd -- "$(dirname -- "$_contain_loader_path")" 2>/dev/null && pwd)"
if [ -n "$_contain_loader_dir" ] && [ -d "$_contain_loader_dir/.." ]; then
    CONTAIN_ROOT="$(CDPATH= cd -- "$_contain_loader_dir/.." 2>/dev/null && pwd)"
    export CONTAIN_ROOT
fi

contain() {
    if [ -z "${CONTAIN_ROOT:-}" ]; then
        printf '%s\n' "contain: CONTAIN_ROOT is not set" >&2
        return 1
    fi

    if [ ! -f "$CONTAIN_ROOT/bin/contain" ]; then
        printf '%s\n' "contain: Linux entrypoint not found at $CONTAIN_ROOT/bin/contain" >&2
        return 1
    fi

    "$CONTAIN_ROOT/bin/contain" "$@"
}

contain_root() {
    printf '%s\n' "${CONTAIN_ROOT:-}"
}

unset _contain_loader_path
unset _contain_loader_dir
