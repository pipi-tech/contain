#!/usr/bin/env bash

set -u

TEST_DIR="$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE[0]}")" 2>/dev/null && pwd)"
REPO_ROOT="$(CDPATH= cd -- "$TEST_DIR/../.." 2>/dev/null && pwd)"
TEMP_ROOT="$(mktemp -d)"
PASSED=0
FAILED=0

cleanup() { rm -rf "$TEMP_ROOT"; }
trap cleanup EXIT

export CONTAIN_TARGETS_DIR="$TEMP_ROOT/targets"
export CONTAIN_TARGET_REGISTRY_DIR="$TEMP_ROOT/registry"
export CONTAIN_TARGET_LOCK_DIR="$TEMP_ROOT/locks"
export CONTAIN_DISCOVERY_DIR="$TEMP_ROOT/discovery"
mkdir -p "$CONTAIN_DISCOVERY_DIR"
printf '%s\n' \
    $'observed_at\thost\tos\tscope\tengine\ttarget\tparent_target\tlayer\tcapability\tavailability\tpermission\tversion\tevidence' \
    $'2026-06-19T20:00:00Z\ttest-host\tlinux\ttarget\tvirsh\ttest-vm\tvirsh\t3\tdiscover-depth\tavailable\tgranted\tqemu\ttest evidence' \
    > "$CONTAIN_DISCOVERY_DIR/targets.tsv"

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

target_directory() {
    local name="$1"
    local target_id
    target_id="$(awk -F '\t' -v name="${name,,}" 'NR > 1 && $1 == name { print $3; exit }' "$CONTAIN_TARGET_REGISTRY_DIR/names.tsv")"
    [ -n "$target_id" ] || return 1
    printf '%s\n' "$CONTAIN_TARGETS_DIR/$target_id"
}

json_get() {
    local path="$1"
    local dotted="$2"
    python3 - "$path" "$dotted" <<'PY'
import json
import sys
with open(sys.argv[1], encoding="utf-8") as handle:
    value = json.load(handle)
for key in sys.argv[2].split("."):
    value = value[key]
if isinstance(value, bool):
    print(str(value).lower())
elif value is None:
    print("null")
else:
    print(value)
PY
}

test_dry_run() {
    local output
    output="$("$REPO_ROOT/bin/contain" target create dry.one --dry-run 2>&1)" || return 1
    printf '%s\n' "$output" | grep -Fq 'dry-run' || return 1
    [ ! -d "$CONTAIN_TARGETS_DIR" ] || [ -z "$(find "$CONTAIN_TARGETS_DIR" -mindepth 1 -print -quit)" ]
}

test_reserved_name() {
    local output code
    output="$("$REPO_ROOT/bin/contain" target create list --yes 2>&1)"
    code="$?"
    [ "$code" -eq 1 ] && printf '%s\n' "$output" | grep -Fq 'reserved'
}

test_empty_target() {
    "$REPO_ROOT/bin/contain" target create empty.one --yes >/dev/null 2>&1 || return 1
    local directory
    directory="$(target_directory empty.one)" || return 1
    [ "$(json_get "$directory/state/current.json" display_state)" = "detached" ] || return 1
    [ -f "$directory/trunk/init.sha256" ]
}

test_duplicate_name() {
    local output code
    output="$("$REPO_ROOT/bin/contain" target create EMPTY.ONE --yes 2>&1)"
    code="$?"
    [ "$code" -eq 1 ] && printf '%s\n' "$output" | grep -Fq 'already exists'
}

test_adopt_quarantine() {
    "$REPO_ROOT/bin/contain" target adopt red.beam --engine virsh --source test-vm --quarantine 'unknown source' --yes >/dev/null 2>&1 || return 1
    local directory
    directory="$(target_directory red.beam)" || return 1
    [ "$(json_get "$directory/state/current.json" lifecycle)" = "quarantined" ] || return 1
    [ "$(json_get "$directory/trunk/init.json" trunk.source.evidence.record.target)" = "test-vm" ] || return 1
    [ "$(json_get "$directory/trunk/init.json" trunk.source.engine_attributes.virsh.native_id)" = "test-vm" ]
    local branch_id node_id
    branch_id="$(json_get "$directory/state/current.json" current_branch_id)"
    node_id="$(json_get "$directory/state/current.json" current_node_id)"
    [ -f "$directory/branches/virsh/$branch_id/nodes/$node_id/node.json" ]
}

test_quarantine_blocks_backend() {
    local output code
    output="$("$REPO_ROOT/bin/contain" start red.beam 2>&1)"
    code="$?"
    [ "$code" -eq 1 ] || return 1
    printf '%s\n' "$output" | grep -Fq 'quarantined' || return 1
    printf '%s\n' "$output" | grep -Fq 'denied'
}

test_release_attached_new() {
    "$REPO_ROOT/bin/contain" target release red.beam --yes >/dev/null 2>&1 || return 1
    local directory
    directory="$(target_directory red.beam)" || return 1
    [ "$(json_get "$directory/state/current.json" display_state)" = "attached_new" ] || return 1
    "$REPO_ROOT/bin/contain" target check red.beam >/dev/null 2>&1
}

test_attached_old() {
    local output
    output="$("$REPO_ROOT/bin/contain" target create old.branch --source-kind history --engine virsh --source old-vm --attachment old --history-root root-1 --yes 2>&1)" || return 1
    printf '%s\n' "$output" | grep -Fq 'attached_old' || return 1
    local directory
    directory="$(target_directory old.branch)" || return 1
    [ "$(json_get "$directory/trunk/init.json" trunk.attachment.history_root_id)" = "root-1" ]
}

test_init_grammars() {
    "$REPO_ROOT/bin/contain" init target init.one --yes >/dev/null 2>&1 || return 1
    "$REPO_ROOT/bin/contain" object.one init --yes >/dev/null 2>&1 || return 1
    target_directory init.one >/dev/null || return 1
    target_directory object.one >/dev/null
}

test_concurrent_duplicate() {
    "$REPO_ROOT/bin/contain" target create race.one --yes >"$TEMP_ROOT/race-1.out" 2>&1 &
    local first_pid=$!
    "$REPO_ROOT/bin/contain" target create race.one --yes >"$TEMP_ROOT/race-2.out" 2>&1 &
    local second_pid=$!
    local first_code second_code
    wait "$first_pid"; first_code=$?
    wait "$second_pid"; second_code=$?
    if [ "$first_code" -eq "$second_code" ]; then return 1; fi
    if ! { [ "$first_code" -eq 0 ] && [ "$second_code" -eq 1 ]; } && ! { [ "$first_code" -eq 1 ] && [ "$second_code" -eq 0 ]; }; then return 1; fi
    [ "$(awk -F '\t' 'NR > 1 && $2 == "race.one" { count++ } END { print count+0 }' "$CONTAIN_TARGET_REGISTRY_DIR/names.tsv")" -eq 1 ]
}

test_index_rebuild() {
    rm -f "$CONTAIN_TARGET_REGISTRY_DIR/names.tsv"
    local output
    output="$("$REPO_ROOT/bin/contain" target list 2>&1)" || return 1
    printf '%s\n' "$output" | grep -Fq 'empty.one' || return 1
    printf '%s\n' "$output" | grep -Fq 'red.beam'
}

test_object_status() {
    local output
    output="$("$REPO_ROOT/bin/contain" red.beam status 2>&1)" || return 1
    printf '%s\n' "$output" | grep -Fq 'target id:' || return 1
    printf '%s\n' "$output" | grep -Fq 'attached_new'
}

test_tamper_detection() {
    "$REPO_ROOT/bin/contain" target create tamper.one --yes >/dev/null 2>&1 || return 1
    local directory output code
    directory="$(target_directory tamper.one)" || return 1
    printf ' \n' >> "$directory/trunk/init.json"
    output="$("$REPO_ROOT/bin/contain" target check tamper.one 2>&1)"
    code="$?"
    [ "$code" -eq 1 ] || return 1
    printf '%s\n' "$output" | grep -Fq 'hash mismatch' || return 1
    ! "$REPO_ROOT/bin/contain" target list | grep -Fq 'tamper.one'
    output="$("$REPO_ROOT/bin/contain" target quarantine tamper.one 'should fail' 2>&1)"
    code="$?"
    [ "$code" -eq 1 ] && printf '%s\n' "$output" | grep -Fq 'integrity failed'
}

test_node_tamper() {
    "$REPO_ROOT/bin/contain" target create node.tamper --source-kind history --engine virsh --source node-native --attachment old --history-root root-2 --yes >/dev/null 2>&1 || return 1
    local directory node_path output code
    directory="$(target_directory node.tamper)" || return 1
    node_path="$(find "$directory/branches" -name node.json -type f -print -quit)"
    [ -n "$node_path" ] || return 1
    printf ' \n' >> "$node_path"
    output="$("$REPO_ROOT/bin/contain" target check node.tamper 2>&1)"
    code="$?"
    [ "$code" -eq 1 ] && printf '%s\n' "$output" | grep -Fq 'node hash mismatch'
}

test_detach_retire() {
    "$REPO_ROOT/bin/contain" target detach red.beam --yes >/dev/null 2>&1 || return 1
    "$REPO_ROOT/bin/contain" target retire red.beam --yes >/dev/null 2>&1 || return 1
    local directory
    directory="$(target_directory red.beam)" || return 1
    [ "$(json_get "$directory/state/current.json" display_state)" = "retired" ] || return 1
    "$REPO_ROOT/bin/contain" target check red.beam >/dev/null 2>&1
}

run_case 'dry-run writes no target files' test_dry_run
run_case 'reserved target name is refused' test_reserved_name
run_case 'empty target creates detached immutable trunk' test_empty_target
run_case 'case-insensitive duplicate target name is refused' test_duplicate_name
run_case 'discovered target adopts evidence into quarantine' test_adopt_quarantine
run_case 'quarantine blocks logical backend fallthrough' test_quarantine_blocks_backend
run_case 'release restores attached_new without changing trunk hash' test_release_attached_new
run_case 'old attachment reports attached_old' test_attached_old
run_case 'host-init namespace and object-init create targets' test_init_grammars
run_case 'concurrent duplicate creation publishes exactly one target' test_concurrent_duplicate
run_case 'deleted TSV index rebuilds from immutable JSON trunks' test_index_rebuild
run_case 'object-form status resolves logical target' test_object_status
run_case 'tampered trunk fails integrity check' test_tamper_detection
run_case 'tampered attachment node fails integrity check' test_node_tamper
run_case 'detach and retire preserve immutable identity' test_detach_retire

echo
printf 'Results: %s passed  %s failed\n' "$PASSED" "$FAILED"
[ "$FAILED" -eq 0 ] || exit 1
echo 'PASS'
