#!/usr/bin/env bash

set -u

TEST_DIR="$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" 2>/dev/null && pwd)"
REPO_ROOT="$(CDPATH= cd -- "$TEST_DIR/../.." 2>/dev/null && pwd)"
TEMP_ROOT="$(mktemp -d)"
TEMP_PROFILE="$TEMP_ROOT/profile"
PASSED=0
FAILED=0

cleanup() {
    rm -rf "$TEMP_ROOT"
}
trap cleanup EXIT

export CONTAIN_PROFILE_PATH="$TEMP_PROFILE"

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

test_shell_dry_run() {
    local output
    output="$("$REPO_ROOT/bin/contain" init --mode shell --dry-run --yes 2>&1)" || return 1
    printf '%s\n' "$output" | grep -Fq 'Shell setup plan:' || return 1
    [ ! -e "$TEMP_PROFILE" ]
}

test_shell_idempotent() {
    "$REPO_ROOT/bin/contain" init --mode shell --yes >/dev/null 2>&1 || return 1
    "$REPO_ROOT/bin/contain" init --mode shell --yes >/dev/null 2>&1 || return 1

    local expected
    local count
    expected=". \"$REPO_ROOT/shell/contain.sh\""
    count="$(grep -Fxc "$expected" "$TEMP_PROFILE")"
    [ "$count" -eq 1 ]
}

test_path_dry_run() {
    local output
    local before_path="$PATH"
    output="$("$REPO_ROOT/bin/contain" init --mode path --dry-run --yes 2>&1)" || return 1
    printf '%s\n' "$output" | grep -Fq 'PATH setup plan:' || return 1
    [ "$PATH" = "$before_path" ]
}

test_invalid_mode() {
    local output
    local code
    output="$("$REPO_ROOT/bin/contain" init --mode invalid --yes 2>&1)"
    code="$?"
    [ "$code" -eq 1 ] || return 1
    printf '%s\n' "$output" | grep -Fq 'invalid mode'
}

run_case 'shell dry-run shows plan without writing profile' test_shell_dry_run
run_case 'shell setup is idempotent' test_shell_idempotent
run_case 'PATH dry-run does not mutate current PATH' test_path_dry_run
run_case 'invalid mode fails cleanly' test_invalid_mode

echo
printf 'Results: %s passed  %s failed\n' "$PASSED" "$FAILED"
[ "$FAILED" -eq 0 ] || exit 1
echo 'PASS'

