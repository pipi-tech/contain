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

out="$(contain list list)"
case "$out" in
    *targetSession*) echo "[PASS] POSIX list categories" ;;
    *)
        echo "[FAIL] POSIX list categories"
        echo "$out"
        exit 1
        ;;
esac

out="$(contain list engine)"
case "$out" in
    *"contain list engine"*) echo "[PASS] POSIX list engine" ;;
    *)
        echo "[FAIL] POSIX list engine"
        echo "$out"
        exit 1
        ;;
esac

out="$(contain list engine verbose)"
case "$out" in
    *snap*) echo "[PASS] POSIX list engine verbose" ;;
    *)
        echo "[FAIL] POSIX list engine verbose"
        echo "$out"
        exit 1
        ;;
esac

out="$(contain list plugin)"
case "$out" in
    *check*) echo "[PASS] POSIX list plugin" ;;
    *)
        echo "[FAIL] POSIX list plugin"
        echo "$out"
        exit 1
        ;;
esac

out="$(contain list snap)"
case "$out" in
    *"contain list snap"*) echo "[PASS] POSIX list snap" ;;
    *)
        echo "[FAIL] POSIX list snap"
        echo "$out"
        exit 1
        ;;
esac

out="$(contain list targetSession)"
case "$out" in
    *"contain list targetSession"*) echo "[PASS] POSIX list targetSession" ;;
    *)
        echo "[FAIL] POSIX list targetSession"
        echo "$out"
        exit 1
        ;;
esac

out="$(contain examples 1 --verbose)"
case "$out" in
    *"Set 01"*"contain check"*) echo "[PASS] POSIX ordered examples" ;;
    *)
        echo "[FAIL] POSIX ordered examples"
        echo "$out"
        exit 1
        ;;
esac

out="$(contain examples request --verbose)"
case "$out" in
    *"names are opaque"*"Bounded handoff prompt"*) echo "[PASS] POSIX request-order prompt" ;;
    *)
        echo "[FAIL] POSIX request-order prompt"
        echo "$out"
        exit 1
        ;;
esac

echo
echo "PASS"
