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
export CONTAIN_DISCOVERY_DIR="$TEMP_ROOT/discovery"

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

test_profile_write_failure() {
    [ -d /proc ] || return 0
    local original_profile="$CONTAIN_PROFILE_PATH"
    local output code
    export CONTAIN_PROFILE_PATH="/proc/contain-test-profile/profile"
    output="$("$REPO_ROOT/bin/contain" init --mode shell --yes 2>&1)"
    code="$?"
    export CONTAIN_PROFILE_PATH="$original_profile"
    [ "$code" -eq 1 ] || return 1
    printf '%s\n' "$output" | grep -Fq 'could not create profile directory'
}

test_interactive_setup_continues_to_discovery() {
    local interactive_profile="$TEMP_ROOT/interactive-profile"
    local interactive_discovery="$TEMP_ROOT/interactive-discovery"
    local original_profile="$CONTAIN_PROFILE_PATH"
    local original_discovery="$CONTAIN_DISCOVERY_DIR"
    local input='1\ny\ny\n'
    local i
    for i in {1..32}; do input+='n\n'; done

    export CONTAIN_PROFILE_PATH="$interactive_profile"
    export CONTAIN_DISCOVERY_DIR="$interactive_discovery"
    printf '%b' "$input" | bash "$REPO_ROOT/install.sh" >/dev/null 2>&1
    local code="$?"
    export CONTAIN_PROFILE_PATH="$original_profile"
    export CONTAIN_DISCOVERY_DIR="$original_discovery"

    [ "$code" -eq 0 ] || return 1
    [ -f "$interactive_profile" ] || return 1
    [ -f "$interactive_discovery/engines.tsv" ]
}

run_case 'shell dry-run shows plan without writing profile' test_shell_dry_run
run_case 'shell setup is idempotent' test_shell_idempotent
run_case 'PATH dry-run does not mutate current PATH' test_path_dry_run
run_case 'invalid mode fails cleanly' test_invalid_mode
run_case 'profile write failure exits 1 with stable text' test_profile_write_failure
run_case 'interactive setup continues to separately consented discovery' test_interactive_setup_continues_to_discovery

echo
printf 'Results: %s passed  %s failed\n' "$PASSED" "$FAILED"
[ "$FAILED" -eq 0 ] || exit 1
echo 'PASS'
