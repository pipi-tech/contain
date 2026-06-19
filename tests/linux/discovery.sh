#!/usr/bin/env bash

set -u

TEST_DIR="$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" 2>/dev/null && pwd)"
REPO_ROOT="$(CDPATH= cd -- "$TEST_DIR/../.." 2>/dev/null && pwd)"
TEMP_ROOT="$(mktemp -d)"
FAKE_BIN="$TEMP_ROOT/bin"
DISCOVERY_DIR="$TEMP_ROOT/discovery"
PASSED=0
FAILED=0

cleanup() { rm -rf "$TEMP_ROOT"; }
trap cleanup EXIT

mkdir -p "$FAKE_BIN"
printf '%s\n' \
    '#!/usr/bin/env bash' \
    'case "$*" in' \
    '  *"list --all --name"*) printf "vm-one\\nvm-two\\n" ;;' \
    '  *"domstate vm-one"*) echo running ;;' \
    '  *"domstate vm-two"*) echo "shut off" ;;' \
    '  *) exit 1 ;;' \
    'esac' > "$FAKE_BIN/virsh"
chmod +x "$FAKE_BIN/virsh"

export PATH="$FAKE_BIN:$PATH"
export CONTAIN_DISCOVERY_DIR="$DISCOVERY_DIR"

run_case() {
    local name="$1"
    shift
    if "$@"; then
        printf '[PASS] %s\n' "$name"
        PASSED=$((PASSED + 1))
    else
        printf '[FAIL] %s\n' "$name"
        FAILED=$((FAILED + 1))
    fi
}

test_breadth_dry_run() {
    local output
    output="$("$REPO_ROOT/bin/contain" discover breadth --dry-run 2>&1)" || return 1
    printf '%s\n' "$output" | grep -Fq '[plan] virsh' || return 1
    [ ! -e "$DISCOVERY_DIR" ]
}

test_breadth_records_engines_only() {
    "$REPO_ROOT/bin/contain" discover breadth --yes >/dev/null 2>&1 || return 1
    [ -f "$DISCOVERY_DIR/engines.tsv" ] || return 1
    [ ! -f "$DISCOVERY_DIR/targets.tsv" ] || return 1
    awk -F '\t' 'NR > 1 && $5 == "virsh" && $10 == "available" { found=1 } END { exit found ? 0 : 1 }' "$DISCOVERY_DIR/engines.tsv"
}

test_virsh_depth() {
    "$REPO_ROOT/bin/contain" discover engine virsh --yes >/dev/null 2>&1 || return 1
    [ -f "$DISCOVERY_DIR/targets.tsv" ] || return 1
    awk -F '\t' 'NR > 1 && $5 == "virsh" && $6 == "vm-one" && $11 == "granted" { found=1 } END { exit found ? 0 : 1 }' "$DISCOVERY_DIR/targets.tsv"
}

test_show() {
    local output
    output="$("$REPO_ROOT/bin/contain" discover show 2>&1)" || return 1
    printf '%s\n' "$output" | grep -Fq 'Engines:' || return 1
    printf '%s\n' "$output" | grep -Fq 'vm-one'
}

test_unsupported_depth() {
    local output code
    output="$("$REPO_ROOT/bin/contain" discover engine qemu --yes 2>&1)"
    code="$?"
    [ "$code" -eq 1 ] || return 1
    printf '%s\n' "$output" | grep -Fq 'depth adapter not implemented'
}

test_registry_write_failure() {
    [ -d /proc ] || return 0
    local original_dir="$CONTAIN_DISCOVERY_DIR"
    local output code
    export CONTAIN_DISCOVERY_DIR="/proc/contain-test-discovery"
    output="$("$REPO_ROOT/bin/contain" discover breadth --yes 2>&1)"
    code="$?"
    export CONTAIN_DISCOVERY_DIR="$original_dir"
    [ "$code" -eq 1 ] || return 1
    printf '%s\n' "$output" | grep -Fq 'could not create registry directory'
}

run_case 'breadth dry-run shows probes without registry writes' test_breadth_dry_run
run_case 'breadth records engine observations without targets' test_breadth_records_engines_only
run_case 'virsh depth records approved target observations' test_virsh_depth
run_case 'show reads persisted observations' test_show
run_case 'unsupported depth adapter exits 1 with stable text' test_unsupported_depth
run_case 'registry write failure exits 1 with stable text' test_registry_write_failure

echo
printf 'Results: %s passed  %s failed\n' "$PASSED" "$FAILED"
[ "$FAILED" -eq 0 ] || exit 1
echo 'PASS'
