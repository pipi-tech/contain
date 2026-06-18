#!/usr/bin/env bash
set -euo pipefail

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/../.." && pwd)"

echo "contain Linux lazy-loader tests"
echo "  repo: $repo_root"
echo

# shellcheck source=/dev/null
. "$repo_root/shell/contain.sh"

out="$(contain version)"
case "$out" in
    contain*) echo "[PASS] POSIX lazy loader" ;;
    *)
        echo "[FAIL] POSIX lazy loader"
        echo "$out"
        exit 1
        ;;
esac

echo
echo "PASS"
